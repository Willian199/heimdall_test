import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

final class _TypeParameterSubstitution extends RecursiveAstVisitor<void> {
  _TypeParameterSubstitution(this.substitutions);

  final Map<String, String> substitutions;
  final replacements = <int, ({int end, String text})>{};
  final _shadowed = <String>{};

  @override
  void visitGenericFunctionType(GenericFunctionType node) {
    final previous = {..._shadowed};
    _shadowed.addAll(node.typeParameters?.typeParameters.map((parameter) => parameter.name.lexeme) ?? const <String>[]);
    super.visitGenericFunctionType(node);
    _shadowed
      ..clear()
      ..addAll(previous);
  }

  @override
  void visitNamedType(NamedType node) {
    final replacement = _shadowed.contains(node.name.lexeme) ? null : substitutions[node.name.lexeme];

    if (replacement != null && node.importPrefix == null && node.typeArguments == null) {
      replacements[node.offset] = (
        end: node.end,
        text: node.question != null && !replacement.endsWith('?') ? '$replacement?' : replacement,
      );
    } else {
      super.visitNamedType(node);
    }
  }
}

/// Stateless source operations; no computed result is retained.
abstract final class TypeParameterSubstitutionProcessor {
  /// Substitutes type references without changing record labels or function-local
  /// generic parameters. The source annotation and its AST remain unchanged.
  static String substituteTypeParameters(TypeAnnotation type, Map<String, String> substitutions) {
    final _TypeParameterSubstitution? visitor;

    if (substitutions.isEmpty) {
      visitor = null;
    } else {
      visitor = _TypeParameterSubstitution(substitutions);
      type.accept(visitor);
    }

    final parts = <String>[];
    var token = type.beginToken;
    final end = type.endToken.end;

    while (token.offset < end) {
      final replacement = visitor?.replacements[token.offset];

      if (replacement != null) {
        parts.add(replacement.text);

        while (token.offset < replacement.end) {
          token = token.next!;
        }
      } else {
        parts.add(token.lexeme);
        token = token.next!;
      }
    }

    return parts.join(' ').normalizedTypeName.replaceAll(',', ', ').replaceAll(', )', ',)');
  }
}
