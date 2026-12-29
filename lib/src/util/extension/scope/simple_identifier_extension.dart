import 'package:heimdall_test/heimdall_test.dart';

/// Locates a written value binding using lexical syntax only.
extension LexicalValueBinding on SimpleIdentifier {
  /// Nearest declaration binding this written value name in its lexical scope.
  AstNode? get lexicalValueBinding {
    final reference = this;
    final name = reference.name;

    for (var ancestor = reference.parent; ancestor != null; ancestor = ancestor.parent) {
      final parameters = switch (ancestor) {
        MethodDeclaration(:final parameters) || FunctionExpression(:final parameters) => parameters?.parameters,
        ConstructorDeclaration(:final parameters) => parameters.parameters,
        _ => null,
      };

      for (final parameter in parameters ?? <FormalParameter>[]) {
        if (parameter.name?.lexeme == name) {
          return parameter;
        }
      }

      if (ancestor is Block) {
        for (final statement in ancestor.statements) {
          if (statement is FunctionDeclarationStatement && statement.functionDeclaration.name.lexeme == name) {
            return statement.functionDeclaration;
          }

          if (statement.offset >= reference.offset) {
            break;
          }

          final declaration = switch (statement) {
            VariableDeclarationStatement(:final variables) => _LexicalBindingExtensionSyntax._declaredBinding(variables, name),
            PatternVariableDeclarationStatement(:final declaration) => _LexicalBindingExtensionSyntax._declaredBinding(declaration.pattern, name),
            _ => null,
          };

          if (declaration != null) {
            return declaration;
          }
        }
      }

      if (ancestor is ForStatement || ancestor is ForElement) {
        final parts = ancestor is ForStatement ? ancestor.forLoopParts : (ancestor as ForElement).forLoopParts;
        final declaration = switch (parts) {
          ForEachPartsWithDeclaration(:final loopVariable, :final iterable) when !iterable.containsNode(reference) =>
            _LexicalBindingExtensionSyntax._declaredBinding(
              loopVariable,
              name,
            ),
          ForEachPartsWithPattern(:final pattern, :final iterable) when !iterable.containsNode(reference) =>
            _LexicalBindingExtensionSyntax._declaredBinding(pattern, name),
          ForPartsWithDeclarations(:final variables) => _LexicalBindingExtensionSyntax._declaredBinding(variables, name),
          ForPartsWithPattern(:final variables) => _LexicalBindingExtensionSyntax._declaredBinding(variables.pattern, name),
          _ => null,
        };

        if (declaration != null) {
          return declaration;
        }
      }

      if (ancestor is CatchClause) {
        for (final parameter in [ancestor.exceptionParameter, ancestor.stackTraceParameter]) {
          if (parameter?.name.lexeme == name) {
            return parameter;
          }
        }
      }

      final pattern = switch (ancestor) {
        IfStatement(:final caseClause, :final thenStatement)
            when thenStatement.containsNode(reference) || (caseClause?.containsNode(reference) ?? false) =>
          caseClause?.guardedPattern.pattern,
        IfElement(:final caseClause, :final thenElement) when thenElement.containsNode(reference) || (caseClause?.containsNode(reference) ?? false) =>
          caseClause?.guardedPattern.pattern,
        SwitchPatternCase(:final guardedPattern) || SwitchExpressionCase(:final guardedPattern) => guardedPattern.pattern,
        _ => null,
      };

      if (pattern != null) {
        final declaration = _LexicalBindingExtensionSyntax._declaredBinding(pattern, name);

        if (declaration != null) {
          return declaration;
        }
      }
    }

    return null;
  }
}

/// Stateless source operations; no computed result is retained.
abstract final class _LexicalBindingExtensionSyntax {
  static AstNode? _declaredBinding(AstNode node, String name) {
    switch (node) {
      case VariableDeclaration(name: final token) || DeclaredIdentifier(name: final token) || DeclaredVariablePattern(name: final token):
        return token.lexeme == name ? node : null;

      default:
        for (final child in node.childEntities.whereType<AstNode>()) {
          final declaration = _LexicalBindingExtensionSyntax._declaredBinding(child, name);

          if (declaration != null) {
            return declaration;
          }
        }

        return null;
    }
  }
}
