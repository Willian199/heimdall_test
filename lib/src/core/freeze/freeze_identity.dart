import 'dart:convert';

import 'package:analyzer/dart/ast/token.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/core/freeze/finding_paths.dart';
import 'package:heimdall_test/src/core/freeze/freeze_store.dart';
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
  final _syntax = <HeimdallSourceFile, _FreezeSyntaxIndex>{};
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
    final resolved = location == null ? null : _paths.resolve(location, findSource: needsSyntax || selected == FreezeAlgorithm.sourceLine);
    final path = resolved?.path;
    final base = <Object?>[path, custom?.diagnosticId ?? finding.message, custom?.targetId];
    final file = resolved?.file;
    final line = finding.line;
    final start = file == null || line == null || line < 1 || line > file.lineInfo.lineCount ? null : file.lineInfo.lineStarts[line - 1];
    final lineEnd = start == null
        ? null
        : line! < file!.lineInfo.lineCount
        ? file.lineInfo.lineStarts[line]
        : file.content.length;
    AstNode? node;
    if (needsSyntax && file != null && start != null && lineEnd != null && file.unit != null && file.parseErrors.isEmpty) {
      var offset = start + (finding.column ?? 1) - 1;
      if (offset >= start && offset < lineEnd) {
        while (offset < lineEnd && _isWhitespace(file.content.codeUnitAt(offset))) {
          offset++;
        }
        if (offset < lineEnd) {
          final index = _syntax.putIfAbsent(file, () => _FreezeSyntaxIndex(file.unit!));
          node = finding.column == null ? index.onLine(start, lineEnd) : index.at(offset);
        }
      }
    }
    final context = switch (selected) {
      FreezeAlgorithm.exactLocation => [line, finding.column],
      FreezeAlgorithm.ignoreLocation => const <Object>[],
      FreezeAlgorithm.sourceLine => start == null ? null : file!.content.substring(start, lineEnd).trim(),
      FreezeAlgorithm.tokens => node == null ? null : _tokens(node, file!, group: hasAlternatives),
      FreezeAlgorithm.structural => _structure(node, file, custom),
    };
    // File-level groups can derive source context from their children. Leaves
    // without context still obey the configured fallback policy.
    if (context == null && !hasAlternatives && onMissingIdentity == FreezeIdentityFallback.fail) {
      throw StateError(
        'Cannot compute ${selected.name} freeze identity for $finding. Supply a custom identityProvider or select exactLocation fallback.',
      );
    }
    final key = <Object?>[
      if (context == null && !hasAlternatives) FreezeAlgorithm.exactLocation.name else selected.name,
      _paths.scopeRoot,
      ...base,
      context ?? (hasAlternatives ? null : [line, finding.column]),
      if (hasAlternatives)
        [
          for (final alternative in finding.alternatives) _alternativeKeys(alternative),
        ],
    ];
    // Project-level findings have no individual file coverage to preserve.
    final coverage = path != null && path != '.' ? path : null;
    return (key: key, path: coverage);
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
      return custom?.symbolId == null
          ? null
          : [
              [custom!.symbolId],
            ];
    }
    final symbols = <Object>[];
    if (custom?.symbolId != null) {
      symbols.add(custom!.symbolId!);
    } else {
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
    }
    final isDeclaration = node is CompilationUnitMember || node is ClassMember || node is VariableDeclaration;
    if (symbols.isEmpty && node is! Directive) {
      return null;
    }
    return [symbols.reversed.toList(), if (!isDeclaration && custom?.targetId == null) _tokens(node, file)];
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
    MethodDeclaration() => ['method', node.name.lexeme, node.isGetter, node.isSetter, node.isStatic],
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
      for (Token? token = node.beginToken; token != null && !token.isEof && token.offset < end; token = token.next) {
        if (token.isSynthetic) {
          continue;
        }
        final comments = <Token>[];
        for (Token? comment = token.precedingComments; comment != null; comment = comment.next) {
          comments.add(comment);
        }
        if (!ignoreWhitespace && previousEnd != null) {
          var position = previousEnd;
          final gap = StringBuffer();
          for (final comment in comments) {
            if (comment.offset >= position && comment.end <= token.offset) {
              gap.write(file.content.substring(position, comment.offset));
              position = comment.end;
            }
          }
          gap.write(file.content.substring(position, token.offset));
          result.add(['whitespace', gap.toString()]);
        }
        if (!ignoreComments) {
          result.addAll(comments.map((comment) => ['comment', comment.lexeme]));
        }
        result.add(['token', token.lexeme]);
        previousEnd = token.end;
      }
      return result;
    });
  }
}

bool _isWhitespace(int character) => character == 32 || character == 9 || character == 10 || character == 13;

/// Indexes syntax once per file; location lookup is binary search plus ancestry.
final class _FreezeSyntaxIndex {
  _FreezeSyntaxIndex(CompilationUnit unit) {
    void collect(AstNode node, int depth) {
      _nodes.add((node: node, depth: depth));
      for (final child in node.childEntities.whereType<AstNode>()) {
        collect(child, depth + 1);
      }
    }

    collect(unit, 0);
    for (Token? token = unit.beginToken; token != null && !token.isEof; token = token.next) {
      if (!token.isSynthetic) {
        _tokens.add(token);
      }
    }
    _nodes.sort((left, right) {
      final offset = left.node.offset.compareTo(right.node.offset);
      return offset == 0 ? left.depth.compareTo(right.depth) : offset;
    });
  }

  final _nodes = <({AstNode node, int depth})>[];
  final _tokens = <Token>[];

  AstNode? onLine(int start, int end) {
    // A line-only diagnostic cannot identify which of several declarations
    // owns the finding. Guessing the first one can merge unrelated violations.
    AstNode? candidate;
    FormalParameter? parameter;
    var ambiguousParameters = false;
    for (var index = _lowerBound(start); index < _nodes.length; index++) {
      final node = _nodes[index].node;
      if (node.offset >= end) {
        break;
      }
      if (node.offset >= start && (node is CompilationUnitMember || node is ClassMember || node is Directive)) {
        if (candidate != null) {
          return null;
        }
        candidate = node;
      } else if (node.offset >= start && node is FormalParameter) {
        ambiguousParameters = ambiguousParameters || parameter != null;
        parameter = node;
      }
    }
    if (candidate != null) {
      return at(candidate.offset);
    }
    // A single parameter on its own line is sufficient source context even
    // when a native diagnostic supplies no column. Keep ambiguous lines strict.
    return ambiguousParameters ? null : parameter;
  }

  int _lowerBound(int offset) {
    var low = 0;
    var high = _nodes.length;
    while (low < high) {
      final middle = (low + high) ~/ 2;
      if (_nodes[middle].node.offset < offset) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    return low;
  }

  AstNode? at(int offset) {
    var tokenLow = 0;
    var tokenHigh = _tokens.length;
    while (tokenLow < tokenHigh) {
      final middle = (tokenLow + tokenHigh) ~/ 2;
      if (_tokens[middle].offset <= offset) {
        tokenLow = middle + 1;
      } else {
        tokenHigh = middle;
      }
    }
    if (tokenLow == 0 || _tokens[tokenLow - 1].end <= offset) {
      return null;
    }
    var low = 0;
    var high = _nodes.length;
    while (low < high) {
      final middle = (low + high) ~/ 2;
      if (_nodes[middle].node.offset <= offset) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    var node = low == 0 ? null : _nodes[low - 1].node;
    while (node != null && (node.offset > offset || node.end <= offset)) {
      node = node.parent;
    }
    // Declaration locations often point at their first type or annotation.
    for (var parent = node?.parent; parent != null && parent.offset == offset; parent = parent.parent) {
      if (parent is CompilationUnitMember || parent is ClassMember || parent is Directive || parent is Expression && parent is! SimpleIdentifier) {
        node = parent;
      }
    }
    for (var parent = node; parent != null; parent = parent.parent) {
      if (parent is Directive) {
        return parent;
      }
    }
    while (node != null && node is! CompilationUnit) {
      if (node is VariableDeclaration ||
          node is CompilationUnitMember ||
          node is ClassMember ||
          node is Directive ||
          node is Statement ||
          node is FormalParameter ||
          node is TypeAnnotation ||
          node is Expression && node is! SimpleIdentifier) {
        return node;
      }
      node = node.parent;
    }
    return null;
  }
}
