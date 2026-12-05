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
  /// Collects writes from cached expressions and memoizes their lexical bindings.
  /// [expressions] is the complete expression snapshot for one source file,
  /// normally `HeimdallSourceFile.expressions`. Only simple-name assignments and
  /// increments/decrements are recorded. Homonymous declarations have separate
  /// write lists; no filesystem or semantic type resolution is used.
  FlowPromotionIndex(Iterable<Expression> expressions) {
    for (final expression in expressions) {
      final target = switch (expression) {
        AssignmentExpression(:final leftHandSide) => leftHandSide,
        PrefixExpression(:final operand, :final operator) ||
        PostfixExpression(:final operand, :final operator) when operator.lexeme == '++' || operator.lexeme == '--' => operand,
        _ => null,
      };
      if (target is SimpleIdentifier) {
        final binding = _bindingOf(target);
        if (binding != null) {
          (_writes[binding] ??= []).add(expression.end);
        }
      }
    }
  }

  final _writes = Map<AstNode, List<int>>.identity();
  final _bindings = Map<SimpleIdentifier, AstNode?>.identity();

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
      if (ancestor is IfStatement) {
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
          if (statement.offset < binding.end || statement is! IfStatement) {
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
      case IsExpression(:final expression, :final notOperator, :final type)
          when expression is SimpleIdentifier &&
              identical(_bindingOf(expression), binding) &&
              truth == (notOperator == null) &&
              !_writtenAfter(binding, condition.end, reference.offset):
        return (name: type.toSource(), annotation: type);
      case BinaryExpression(:final leftOperand, :final rightOperand, :final operator):
        final token = operator.lexeme;
        if (token == '&&' && truth || token == '||' && !truth) {
          return _underCondition(rightOperand, truth, reference, binding, _underCondition(leftOperand, truth, reference, binding, current));
        }
        final comparedToNull =
            leftOperand is SimpleIdentifier && identical(_bindingOf(leftOperand), binding) && rightOperand is NullLiteral ||
            rightOperand is SimpleIdentifier && identical(_bindingOf(rightOperand), binding) && leftOperand is NullLiteral;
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
  bool _writtenAfter(AstNode binding, int guardEnd, int referenceOffset) =>
      (_writes[binding] ?? const []).any((end) => end > guardEnd && end <= referenceOffset);

  AstNode? _bindingOf(SimpleIdentifier reference) => _bindings.putIfAbsent(reference, () {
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
            VariableDeclarationStatement(:final variables) => _declaredBinding(variables, name),
            PatternVariableDeclarationStatement(:final declaration) => _declaredBinding(declaration.pattern, name),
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
          ForEachPartsWithDeclaration(:final loopVariable, :final iterable) when !iterable.containsNode(reference) => _declaredBinding(
            loopVariable,
            name,
          ),
          ForEachPartsWithPattern(:final pattern, :final iterable) when !iterable.containsNode(reference) => _declaredBinding(pattern, name),
          ForPartsWithDeclarations(:final variables) => _declaredBinding(variables, name),
          ForPartsWithPattern(:final variables) => _declaredBinding(variables.pattern, name),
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
        final declaration = _declaredBinding(pattern, name);
        if (declaration != null) {
          return declaration;
        }
      }
    }
    return null;
  });
}

AstNode? _declaredBinding(AstNode node, String name) {
  switch (node) {
    case VariableDeclaration(name: final token) || DeclaredIdentifier(name: final token) || DeclaredVariablePattern(name: final token):
      return token.lexeme == name ? node : null;
    default:
      for (final child in node.childEntities.whereType<AstNode>()) {
        final declaration = _declaredBinding(child, name);
        if (declaration != null) {
          return declaration;
        }
      }
      return null;
  }
}
