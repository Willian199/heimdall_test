import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';

abstract final class _RegexPatterns {
  static final nullableSuffix = RegExp(r'\?$');
}

/// Conservative local type promotions over one cached expression snapshot.
///
/// Only lexical bindings and dominating `is`/null guards are used. A write
/// between the guard and the reference invalidates that guard's information.
@internal
final class FlowPromotionIndex {
  /// Reads the write metadata supplied by the source file model.
  /// The expressions come from the complete expression snapshot for one file,
  /// normally `HeimdallSourceFile.expressions`. Only simple-name assignments and
  /// increments/decrements are recorded. Homonymous declarations have separate
  /// write lists; no filesystem or semantic type resolution is used.
  const FlowPromotionIndex(this._writes);

  final List<BindingWrites> _writes;

  /// Applies known guards within the lexical scope of [binding].
  /// [reference] is the identifier being read; [declaredType] is its type name
  /// before promotion. [binding] is the variable or formal parameter establishing
  /// that lexical scope. A write after a guard invalidates that guard. The optional
  /// returned annotation is an original guard node, not a synthesized AST node.
  ({String name, TypeAnnotation? annotation}) promotedType(SimpleIdentifier reference, String declaredType, AstNode binding) {
    final assumptions = <({Expression condition, bool truth})>[];
    final scope = binding is FormalParameter
        ? binding.thisOrAncestorMatching((node) => node is MethodDeclaration || node is ConstructorDeclaration || node is FunctionExpression)
        : binding.thisOrAncestorMatching((node) => node is Block || node is ForStatement || node is ForElement);

    for (var ancestor = reference.parent; ancestor != null; ancestor = ancestor.parent) {
      if (ancestor is ConditionalExpression) {
        if (ancestor.thenExpression.containsNode(reference)) {
          assumptions.add((condition: ancestor.condition, truth: true));
        } else if (ancestor.elseExpression.containsNode(reference)) {
          assumptions.add((condition: ancestor.condition, truth: false));
        }
      } else if (ancestor is IfStatement && ancestor.caseClause == null) {
        if (ancestor.thenStatement.containsNode(reference)) {
          assumptions.add((condition: ancestor.expression, truth: true));
        } else if (ancestor.elseStatement case final branch? when branch.containsNode(reference)) {
          assumptions.add((condition: ancestor.expression, truth: false));
        }
      } else if (ancestor is Block) {
        for (final statement in ancestor.statements) {
          if (statement.offset >= reference.offset || statement.containsNode(reference)) {
            break;
          }

          if (statement.offset < binding.end) {
            continue;
          }
          if (statement is ExpressionStatement && statement.expression is AsExpression) {
            assumptions.add((condition: statement.expression, truth: true));
            continue;
          }
          if (statement is! IfStatement || statement.caseClause != null) {
            continue;
          }

          final thenExits = _exits(statement.thenStatement);
          final elseExits = statement.elseStatement != null && _exits(statement.elseStatement!);

          if (thenExits != elseExits) {
            assumptions.add((condition: statement.expression, truth: elseExits));
          }
        }
      }

      if (ancestor == scope) {
        break;
      }
    }

    if (assumptions.isEmpty) {
      return (name: declaredType, annotation: null);
    }
    assumptions.sort((a, b) => a.condition.offset.compareTo(b.condition.offset));
    ({String name, TypeAnnotation? annotation}) type = (name: declaredType, annotation: null);

    for (final assumption in assumptions) {
      type = _underCondition(assumption.condition, assumption.truth, reference, binding, type);
    }

    return type;
  }

  bool _exits(Statement statement) => switch (statement) {
    ReturnStatement() => true,
    ExpressionStatement(:final expression) => expression is ThrowExpression || expression is RethrowExpression,
    Block(:final statements) => statements.isNotEmpty && _exits(statements.last),
    IfStatement(:final thenStatement, :final elseStatement) => elseStatement != null && _exits(thenStatement) && _exits(elseStatement),
    _ => false,
  };

  ({String name, TypeAnnotation? annotation}) _underCondition(
    Expression condition,
    bool truth,
    SimpleIdentifier reference,
    AstNode binding,
    ({String name, TypeAnnotation? annotation}) current,
  ) {
    switch (condition) {
      case ParenthesizedExpression(:final expression):
        return _underCondition(expression, truth, reference, binding, current);

      case PrefixExpression(:final operator, :final operand) when operator.lexeme == '!':
        return _underCondition(operand, !truth, reference, binding, current);

      case AsExpression(:final expression, :final type)
          when expression is SimpleIdentifier &&
              identical(expression.lexicalValueBinding, binding) &&
              !_writtenAfter(binding, condition.end, reference.offset):
        return (name: type.toSource(), annotation: type);

      case IsExpression(:final expression, :final notOperator, :final type)
          when expression is SimpleIdentifier &&
              identical(expression.lexicalValueBinding, binding) &&
              truth == (notOperator == null) &&
              !_writtenAfter(binding, condition.end, reference.offset):
        return (name: type.toSource(), annotation: type);

      case BinaryExpression(:final leftOperand, :final rightOperand, :final operator):
        final token = operator.lexeme;

        if (token == '&&' && truth || token == '||' && !truth) {
          final afterLeft = _underCondition(leftOperand, truth, reference, binding, current);

          return _underCondition(rightOperand, truth, reference, binding, afterLeft);
        }

        final comparedToNull =
            leftOperand is SimpleIdentifier && identical(leftOperand.lexicalValueBinding, binding) && rightOperand is NullLiteral ||
            rightOperand is SimpleIdentifier && identical(rightOperand.lexicalValueBinding, binding) && leftOperand is NullLiteral;

        if ((token == '==' || token == '!=') && comparedToNull && !_writtenAfter(binding, condition.end, reference.offset)) {
          final nonNull = truth == (token == '!=');
          return (name: nonNull ? current.name.replaceFirst(_RegexPatterns.nullableSuffix, '') : 'Null', annotation: current.annotation);
        }

      default:
        break;
    }

    return current;
  }

  // Check writes after the individual guard, including later operands in its
  // enclosing condition. Assignment effects occur after their right-hand side.
  bool _writtenAfter(AstNode binding, int guardEnd, int referenceOffset) {
    for (final write in _writes) {
      if (identical(write.binding, binding)) {
        return write.positions.any((end) => end > guardEnd && end <= referenceOffset);
      }
    }

    return false;
  }
}
