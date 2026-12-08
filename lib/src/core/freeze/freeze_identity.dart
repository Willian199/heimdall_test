import 'dart:convert';

import 'package:analyzer/dart/ast/token.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/core/freeze/finding_paths.dart';
import 'package:heimdall_test/src/core/freeze/freeze_store.dart';
import 'package:heimdall_test/src/core/freeze/freeze_syntax_index.dart';
import 'package:meta/meta.dart';

/// Builds occurrence identities from portable locations and snapshot syntax.
@internal
final class FreezeIdentityResolver {
  FreezeIdentityResolver(
    this.project, {
    required FindingPaths paths,
    required this.algorithm,
    required this.algorithmsByDiagnostic,
    required this.ignoreComments,
    required this.ignoreWhitespace,
    required this.onMissingIdentity,
    required this.identityProvider,
  }) : _paths = paths;

  final HeimdallProject project;
  final FreezeAlgorithm algorithm;
  final Map<String, FreezeAlgorithm> algorithmsByDiagnostic;
  final bool ignoreComments;
  final bool ignoreWhitespace;
  final FreezeIdentityFallback onMissingIdentity;
  final FreezeIdentityProvider? identityProvider;
  final FindingPaths _paths;
  final _syntax = <HeimdallSourceFile, FreezeSyntaxIndex>{};
  final _tokenKeys = <(AstNode, int), List<Object>>{};

  FreezeEntry entryFor(HeimdallValidationInfo finding) {
    final identity = _identityFor(finding);
    return FreezeEntry(jsonEncode(identity.key), identity.path);
  }

  ({List<Object?> key, String? path}) _identityFor(HeimdallValidationInfo finding) {
    final custom = identityProvider?.call(finding, project);

    for (final value in [custom?.diagnosticId, custom?.symbolId, custom?.targetId]) {
      if (value != null && value.trim().isEmpty) {
        throw ArgumentError('Custom freeze identity fields must be nonempty when supplied.');
      }
    }

    final selected = algorithmsByDiagnostic[custom?.diagnosticId] ?? algorithm;
    final hasAlternatives = finding.alternatives.isNotEmpty;
    final needsSyntax = selected == FreezeAlgorithm.tokens || selected == FreezeAlgorithm.structural;
    final location = finding.filePath;
    final resolved = location == null
        ? null
        : _paths.resolve(
            location,
            findSource: needsSyntax || selected == FreezeAlgorithm.sourceLine,
          );
    final path = resolved?.path;
    final file = resolved?.file;
    final line = finding.line;
    final sourceLine = _lineRange(file, line);
    final node = needsSyntax ? _syntaxNode(file, sourceLine, finding.column) : null;
    final context = switch (selected) {
      FreezeAlgorithm.exactLocation => [line, finding.column],
      FreezeAlgorithm.ignoreLocation => const <Object>[],
      FreezeAlgorithm.sourceLine => sourceLine == null ? null : file!.content.substring(sourceLine.start, sourceLine.end).trim(),
      FreezeAlgorithm.tokens => node == null ? null : _tokens(node, file!, group: hasAlternatives),
      FreezeAlgorithm.structural => _structure(node, file, custom),
    };

    // File-level groups can derive source context from their children. Leaves
    // without context still obey the configured fallback policy.
    if (context == null && !hasAlternatives && onMissingIdentity == FreezeIdentityFallback.fail) {
      throw StateError(
        'Cannot compute ${selected.name} freeze identity for $finding. Supply a custom identityProvider or select a fallback strategy.',
      );
    }

    final fallback = onMissingIdentity == FreezeIdentityFallback.exactLocation ? FreezeAlgorithm.exactLocation : FreezeAlgorithm.ignoreLocation;
    final effective = context == null && !hasAlternatives ? fallback : selected;
    final key = <Object?>[
      effective.name,
      _paths.scopeRoot,
      path,
      custom?.diagnosticId ?? finding.message,
      custom?.targetId,
      context ??
          (hasAlternatives
              ? null
              : effective == FreezeAlgorithm.exactLocation
              ? [line, finding.column]
              : const <Object>[]),
      if (hasAlternatives)
        [
          for (final alternative in finding.alternatives) _alternativeKeys(alternative),
        ],
    ];

    // Project-level findings have no individual file coverage to preserve.
    final coverage = path != null && path != '.' ? path : null;
    return (key: key, path: coverage);
  }

  static ({int start, int end})? _lineRange(HeimdallSourceFile? file, int? line) {
    if (file == null || line == null || line < 1 || line > file.lineInfo.lineCount) {
      return null;
    }

    return (
      start: file.lineInfo.lineStarts[line - 1],
      end: line < file.lineInfo.lineCount ? file.lineInfo.lineStarts[line] : file.content.length,
    );
  }

  AstNode? _syntaxNode(HeimdallSourceFile? file, ({int start, int end})? line, int? column) {
    if (file == null || line == null || file.unit == null || file.parseErrors.isNotEmpty) {
      return null;
    }

    var offset = line.start + (column ?? 1) - 1;
    if (offset < line.start || offset >= line.end) {
      return null;
    }

    while (offset < line.end && _isWhitespace(file.content.codeUnitAt(offset))) {
      offset++;
    }

    if (offset == line.end) {
      return null;
    }

    final index = _syntax.putIfAbsent(file, () => FreezeSyntaxIndex(file.unit!));
    return column == null ? index.onLine(line.start, line.end) : index.at(offset);
  }

  List<List<Object?>> _alternativeKeys(HeimdallFindingAlternative alternative) {
    final keys = [for (final detail in alternative.findings) _identityFor(detail).key];
    if (keys.length < 2) {
      return keys;
    }

    final encoded = [for (final key in keys) (key: key, text: jsonEncode(key))]..sort((left, right) => left.text.compareTo(right.text));
    return [for (final identity in encoded) identity.key];
  }

  Object? _structure(AstNode? node, HeimdallSourceFile? file, FreezeIdentity? custom) {
    if (node == null || file == null) {
      final symbol = custom?.symbolId;
      return symbol == null
          ? null
          : [
              [symbol],
            ];
    }

    final symbols = custom?.symbolId == null ? _owningSymbols(node, file) : <Object>[custom!.symbolId!];
    final isDeclaration = node is CompilationUnitMember || node is ClassMember || node is VariableDeclaration;
    if (symbols.isEmpty && node is! Directive) {
      return null;
    }

    return [
      symbols.reversed.toList(),
      if (!isDeclaration && custom?.targetId == null) _tokens(node, file),
    ];
  }

  List<Object> _owningSymbols(AstNode node, HeimdallSourceFile file) {
    final symbols = <Object>[];

    for (AstNode? current = node; current != null; current = current.parent) {
      // A field variable is the symbol. Its siblings do not participate in
      // its identity, even though they share the original field AST node.
      final name = current is FieldDeclaration && node is VariableDeclaration ? null : _symbol(current);
      if (name != null) {
        symbols.add(name);
      } else if (current is ExtensionDeclaration && current.name == null) {
        symbols.add(['unnamedExtension', _tokens(current, file)]);
      }
    }

    return symbols;
  }

  Object? _symbol(AstNode node) => switch (node) {
    ExtensionDeclaration(:final name) when name == null => null,
    ClassDeclaration() => ['class', (node as CompilationUnitMember).name],
    ClassTypeAlias() => ['classAlias', (node as CompilationUnitMember).name],
    MixinDeclaration() => ['mixin', (node as CompilationUnitMember).name],
    EnumDeclaration() => ['enum', (node as CompilationUnitMember).name],
    ExtensionDeclaration() => ['extension', (node as CompilationUnitMember).name],
    ExtensionTypeDeclaration() => ['extensionType', (node as CompilationUnitMember).name],
    FunctionDeclaration() => ['function', node.name.lexeme, node.isGetter, node.isSetter],
    TypeAlias() => ['alias', node.name.lexeme],
    MethodDeclaration() => [
      'method',
      node.name.lexeme,
      node.isGetter,
      node.isSetter,
      node.isStatic,
    ],
    ConstructorDeclaration() => ['constructor', node.name?.lexeme ?? 'new'],
    FieldDeclaration() => ['field', node.syntaxName],
    TopLevelVariableDeclaration() => ['variables', (node as CompilationUnitMember).name],
    VariableDeclaration() => ['variable', node.name.lexeme],
    _ => null,
  };

  List<Object> _tokens(AstNode node, HeimdallSourceFile file, {bool group = false}) {
    final end = switch (node) {
      ClassDeclaration(:final body) => body.offset,
      MixinDeclaration(:final body) => body.offset,
      EnumDeclaration(:final body) => body.offset,
      ExtensionDeclaration(:final body) => body.offset,
      ExtensionTypeDeclaration(:final body) => body.offset,
      MethodDeclaration(:final body) => body.offset,
      // Initializers are executable causes, not part of a group's declaration
      // identity. Individual constructor diagnostics retain their full context.
      ConstructorDeclaration(:final parameters) when group => parameters.end,
      ConstructorDeclaration(:final body) => body.offset,
      FunctionDeclaration(:final functionExpression) => functionExpression.body.offset,
      _ => node.end,
    };

    return _tokenKeys.putIfAbsent((node, end), () {
      final result = <Object>[];
      int? previousEnd;
      for (Token? token = node.firstCodeToken; token != null && !token.isEof && token.offset < end; token = token.next) {
        if (token.isSynthetic) {
          continue;
        }

        if (!ignoreWhitespace && previousEnd != null) {
          result.add(['whitespace', _whitespaceBefore(token, previousEnd, file.content)]);
        }

        if (!ignoreComments) {
          for (Token? comment = token.precedingComments; comment != null; comment = comment.next) {
            result.add(['comment', comment.lexeme]);
          }
        }

        result.add(['token', token.lexeme]);
        previousEnd = token.end;
      }

      return result;
    });
  }

  // Remove comments from the gap while retaining all surrounding whitespace.
  static String _whitespaceBefore(Token token, int previousEnd, String content) {
    var position = previousEnd;
    final gap = StringBuffer();
    for (Token? comment = token.precedingComments; comment != null; comment = comment.next) {
      if (comment.offset >= position && comment.end <= token.offset) {
        gap.write(content.substring(position, comment.offset));
        position = comment.end;
      }
    }
    gap.write(content.substring(position, token.offset));
    return gap.toString();
  }
}

bool _isWhitespace(int character) => character == 32 || character == 9 || character == 10 || character == 13;
