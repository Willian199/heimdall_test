import 'package:analyzer/dart/ast/visitor.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/mapper/processor/member_relationship_index.dart';
import 'package:heimdall_test/src/mapper/processor/returned_constructor_parameter_index.dart';

/// Analyzes the syntax owned by one imported member.
final class MemberProcessor {
  /// Creates a stateless member processor.
  const MemberProcessor();

  /// Calculates all supported return relationships for this member.
  MemberReturnAnalysis analyzeReturns(HeimdallMember member) {
    final node = member.node;
    if (node is! MethodDeclaration) {
      return (returnedListFields: const {}, returnedListFieldsInEveryReturn: const {}, forwardedConstructorFields: const {});
    }

    final returnCollector = _ReturnExpressionVisitor();
    node.body.accept(returnCollector);

    final expressions = returnCollector.expressions;
    if (expressions.isEmpty) {
      return (returnedListFields: const {}, returnedListFieldsInEveryReturn: const {}, forwardedConstructorFields: const {});
    }

    final returnedLists = MemberRelationshipIndex(expressions).collect();
    final forwardedFields = ReturnedConstructorParameterIndex(
      expressions,
      owner: member.owner,
      parameterNames: member.parameterNames,
    ).fieldsUpdatedInEveryReturn;

    return (
      returnedListFields: returnedLists.fields,
      returnedListFieldsInEveryReturn: returnedLists.everyReturn,
      forwardedConstructorFields: forwardedFields,
    );
  }
}

/// One traversal supplies every projection of normal return paths.
final class _ReturnExpressionVisitor extends RecursiveAstVisitor<void> {
  final expressions = <Expression?>[];

  @override
  void visitExpressionFunctionBody(ExpressionFunctionBody node) => _collect(node.expression);

  @override
  void visitReturnStatement(ReturnStatement node) => _collect(node.expression);

  @override
  void visitFunctionExpression(FunctionExpression node) {}

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {}

  @override
  void visitTryStatement(TryStatement node) {
    final block = node.finallyBlock;

    if (block != null && block.alwaysExits) {
      block.accept(this);
    } else {
      super.visitTryStatement(node);
    }
  }

  void _collect(Expression? expression) {
    switch (expression) {
      case ThrowExpression() || RethrowExpression():
        return;

      case ParenthesizedExpression(:final expression):
        _collect(expression);

      case ConditionalExpression(:final thenExpression, :final elseExpression):
        _collect(thenExpression);
        _collect(elseExpression);

      case SwitchExpression(:final cases):
        for (final branch in cases) {
          _collect(branch.expression);
        }

      default:
        expressions.add(expression);
    }
  }
}
