import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:meta/meta.dart';

/// Collects a function's exits without traversing nested functions.
@internal
final class FunctionReturnCollector extends RecursiveAstVisitor<void> {
  /// Returned expressions, including null entries for bare returns.
  final values = <Expression?>[];

  /// Yields in source order.
  final yields = <YieldStatement>[];

  @override
  void visitFunctionExpression(FunctionExpression node) {}

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {}

  @override
  void visitReturnStatement(ReturnStatement node) => values.add(node.expression);

  @override
  void visitYieldStatement(YieldStatement node) => yields.add(node);

  /// Returns null if an implicit null return cannot be proved or excluded.
  static bool? canCompleteNormally(Statement statement) {
    switch (statement) {
      case ReturnStatement():
        return false;

      case ExpressionStatement(:final expression):
        return expression is! ThrowExpression && expression is! RethrowExpression;

      case Block(:final statements):
        bool? completes = true;

        for (final child in statements) {
          final next = canCompleteNormally(child);

          if (next == false) {
            return false;
          }

          if (next == null) {
            completes = null;
          }
        }

        return completes;

      case IfStatement(:final expression, :final thenStatement, :final elseStatement):
        if (expression is BooleanLiteral) {
          if (expression.value) {
            return canCompleteNormally(thenStatement);
          }

          return elseStatement == null ? true : canCompleteNormally(elseStatement);
        }

        final thenCompletes = canCompleteNormally(thenStatement);
        final elseCompletes = elseStatement == null ? true : canCompleteNormally(elseStatement);
        return thenCompletes == true || elseCompletes == true
            ? true
            : thenCompletes == false && elseCompletes == false
            ? false
            : null;

      case TryStatement(:final body, :final catchClauses, :final finallyBlock):
        final finallyCompletes = finallyBlock == null ? true : canCompleteNormally(finallyBlock);

        if (finallyCompletes != true) {
          return finallyCompletes;
        }

        final branches = [
          canCompleteNormally(body),
          for (final clause in catchClauses) canCompleteNormally(clause.body),
        ];
        return branches.contains(true)
            ? true
            : branches.contains(null)
            ? null
            : false;

      case VariableDeclarationStatement() ||
          PatternVariableDeclarationStatement() ||
          FunctionDeclarationStatement() ||
          EmptyStatement() ||
          AssertStatement():
        return true;

      default:
        return null;
    }
  }
}
