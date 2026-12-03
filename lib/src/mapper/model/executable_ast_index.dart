import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

/// Internal expression index.
final class ExecutableAstIndex {
  /// Collects expressions from the given roots.
  /// [roots] should be distinct, non-overlapping AST roots when querying slices
  /// with [expressionsFor]. Includes nested closures, defaults and metadata below
  /// each root, in traversal order. No type resolution or file reads occur.
  ExecutableAstIndex(Iterable<AstNode> roots) {
    final visitor = _ExpressionVisitor();
    for (final root in roots) {
      final start = visitor.expressions.length;
      root.accept(visitor);
      if (visitor.expressions.length > start) {
        _ranges[root] = (start, visitor.expressions.length);
      }
    }
    expressions = List.unmodifiable(visitor.expressions);
  }

  /// Expressions in source traversal order, including nested closures.
  late final List<Expression> expressions;

  final _ranges = <AstNode, (int, int)>{};
  final _scopedExpressions = <AstNode, List<Expression>>{};

  /// Reuses the expression slice collected for an original root.
  /// [root] must be the same node instance supplied to the constructor. Returns
  /// an unmodifiable list; unknown roots and roots without expressions return
  /// an empty list. Arbitrary descendants are not separate indexed roots.
  List<Expression> expressionsFor(AstNode root) {
    final range = _ranges[root];
    if (range == null) {
      return const [];
    }
    return _scopedExpressions.putIfAbsent(root, () => List.unmodifiable(expressions.getRange(range.$1, range.$2)));
  }
}

final class _ExpressionVisitor extends GeneralizingAstVisitor<void> {
  final expressions = <Expression>[];

  @override
  void visitExpression(Expression node) {
    expressions.add(node);
    super.visitExpression(node);
  }
}
