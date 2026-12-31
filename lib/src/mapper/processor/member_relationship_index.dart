import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';

/// Field entries in the return expressions already collected for one member.
@internal
final class MemberRelationshipIndex {
  /// Collects direct field entries in returned list literals.
  /// The member processor supplies individual return paths, excluding nested
  /// functions and throws. Explicit `this` references and lexical shadowing
  /// are handled syntactically without resolved analyzer types.
  const MemberRelationshipIndex(this._returns);

  final Iterable<Expression?> _returns;

  /// Collects all returned fields and the fields guaranteed in every return.
  ({Set<String> fields, Set<String> everyReturn}) collect() {
    final fields = <String>{};
    Set<String>? fieldsInEveryReturn;

    for (final expression in _returns) {
      final guaranteedFields = <String>{};

      if (expression is ListLiteral) {
        for (final element in expression.elements) {
          guaranteedFields.addAll(_ReturnedListSyntax.collectFields(element, fields));
        }
      }

      if (fieldsInEveryReturn == null) {
        fieldsInEveryReturn = guaranteedFields;
      } else {
        fieldsInEveryReturn.retainAll(guaranteedFields);
      }
    }

    return (
      fields: Set.unmodifiable(fields),
      everyReturn: Set.unmodifiable(fieldsInEveryReturn ?? <String>{}),
    );
  }
}

/// Reads direct field entries and conditional guarantees in list syntax.
abstract final class _ReturnedListSyntax {
  // Adds every written field and returns the fields guaranteed by this element
  // in the same traversal, including conditional and loop elements.
  static Set<String> collectFields(CollectionElement element, Set<String> fields) {
    if (element is Expression) {
      final name = _fieldName(element);
      if (name == null) {
        return {};
      }
      fields.add(name);
      return {name};
    }

    if (element is IfElement) {
      final thenFields = collectFields(element.thenElement, fields);
      final alternative = element.elseElement;
      if (alternative == null) {
        return {};
      }
      final elseFields = collectFields(alternative, fields);
      return thenFields..retainAll(elseFields);
    }

    if (element is ForElement) {
      collectFields(element.body, fields);
    }

    return {};
  }

  static String? _fieldName(Expression expression) {
    if (expression is ParenthesizedExpression) {
      return _fieldName(expression.expression);
    }

    if (expression is PropertyAccess && expression.target is ThisExpression) {
      return expression.propertyName.name;
    }

    if (expression is! SimpleIdentifier || _isShadowed(expression)) {
      return null;
    }

    return expression.name;
  }

  static bool _isShadowed(SimpleIdentifier identifier) {
    final name = identifier.name;

    for (var parent = identifier.parent; parent != null; parent = parent.parent) {
      if (parent is MethodDeclaration) {
        return parent.parameters?.parameters.any((parameter) => parameter.name?.lexeme == name) ?? false;
      }

      if (parent is Block) {
        for (final statement in parent.statements) {
          // A declaration later in the block cannot shadow this reference.
          if (statement.offset >= identifier.offset) {
            break;
          }

          if (statement is VariableDeclarationStatement && statement.variables.variables.any((variable) => variable.name.lexeme == name)) {
            return true;
          }

          if (statement is FunctionDeclarationStatement && statement.functionDeclaration.name.lexeme == name) {
            return true;
          }

          if (statement is PatternVariableDeclarationStatement && statement.declaration.pattern.declaresName(name)) {
            return true;
          }
        }
      }

      if (parent is ForStatement &&
          !(parent.forLoopParts is ForEachParts && (parent.forLoopParts as ForEachParts).iterable.containsNode(identifier)) &&
          parent.forLoopParts.declaresName(name)) {
        return true;
      }

      if (parent is ForElement && parent.forLoopParts.declaresName(name)) {
        return true;
      }

      if (parent is CatchClause && (parent.exceptionParameter?.name.lexeme == name || parent.stackTraceParameter?.name.lexeme == name)) {
        return true;
      }

      if (parent is IfStatement &&
          parent.caseClause != null &&
          parent.thenStatement.offset <= identifier.offset &&
          identifier.end <= parent.thenStatement.end &&
          (parent.caseClause!).declaresName(name)) {
        return true;
      }

      if (parent is SwitchPatternCase && parent.guardedPattern.pattern.declaresName(name)) {
        return true;
      }

      if (parent is IfElement &&
          parent.caseClause != null &&
          parent.thenElement.containsNode(identifier) &&
          parent.caseClause!.guardedPattern.pattern.declaresName(name)) {
        return true;
      }

      if (parent is SwitchExpressionCase && parent.guardedPattern.pattern.declaresName(name)) {
        return true;
      }
    }

    return false;
  }
}
