import 'package:analyzer/dart/ast/visitor.dart';
import 'package:heimdall_test/heimdall_test.dart';

/// Collects constructor syntax and expressions from declarations and executable roots.
///
/// The owning model retains the result lazily. Declaration expressions are shared
/// by value and receiver-access projections; member expressions stay within their
/// executable roots. Traversal includes nested function bodies and defaults, but
/// does not decide what any name or expression means.
final class DeclarationProcessor {
  /// Creates a stateless syntax collector.
  ///
  /// Each call creates its own visitor. The owning model, rather than this
  /// processor, controls whether the collected list is reused.
  const DeclarationProcessor();

  /// Combines the primary declaration and body constructors without creating
  /// synthetic members or losing the tokens used by rule diagnostics.
  List<WrittenConstructor> collectConstructors(HeimdallDeclaration declaration) {
    final primary = declaration.primaryConstructor;
    final body = declaration.constructors;
    if (primary == null && body.isEmpty) {
      return const [];
    }
    return List.unmodifiable([
      if (primary != null)
        (
          node: primary,
          name: primary.constructorName?.name.lexeme ?? 'new',
          nameOffset: primary.constructorName?.name.offset ?? primary.typeName.offset,
          constOffset: primary.constKeyword?.offset,
          factoryOffset: null,
          parameters: primary.formalParameters,
        ),
      for (final constructor in body)
        (
          node: constructor,
          name: constructor.syntaxName,
          nameOffset: constructor.name?.offset,
          constOffset: constructor.constKeyword?.offset,
          factoryOffset: constructor.factoryKeyword?.offset,
          parameters: constructor.parameters,
        ),
    ]);
  }

  /// Returns an immutable expression list from a full traversal of [node].
  ///
  /// Original nodes are added before visiting their children, in AST visitor
  /// order. Nested closures, parameter defaults and annotations are included;
  /// no evaluation, inferred types or resolved destination data is produced.
  List<Expression> collectExpressions(CompilationUnitMember node) {
    final visitor = _ExpressionVisitor();
    node.accept(visitor);

    return List.unmodifiable(visitor.expressions);
  }

  /// Collects original expressions within the supplied disjoint executable roots.
  ///
  /// Roots are visited in their supplied source order, including nested closures
  /// and defaults. Other members and annotations outside the roots are not visited.
  List<Expression> collectExpressionsIn(Iterable<AstNode> roots) {
    final visitor = _ExpressionVisitor();

    for (final root in roots) {
      root.accept(visitor);
    }

    return List.unmodifiable(visitor.expressions);
  }
}

/// Accumulates original expression nodes for one declaration traversal.
///
/// Generalizing visitation routes every expression subtype through one hook;
/// visiting children after insertion keeps parent expressions before descendants.
final class _ExpressionVisitor extends GeneralizingAstVisitor<void> {
  final expressions = <Expression>[];

  @override
  void visitExpression(Expression node) {
    expressions.add(node);
    super.visitExpression(node);
  }
}
