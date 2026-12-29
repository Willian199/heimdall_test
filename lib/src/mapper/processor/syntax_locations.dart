import 'package:analyzer/dart/ast/token.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';

/// Builds position-based AST and token metadata for one parsed source unit.
///
/// Node depth helps distinguish enclosing syntax at the same offset; code tokens
/// and declaration anchors support later location and syntax queries. This is
/// source metadata only, not a namespace index or a retained semantic analysis.
/// The source model's lazy field owns the result; the processor stores no state.
abstract final class SyntaxLocationProcessor {
  /// Returns immutable node, code-token and anchor lists for [unit].
  ///
  /// Nodes are sorted by offset then depth, with the unit at depth zero. Tokens
  /// follow the code token chain, excluding synthetic tokens and EOF. Anchors
  /// are top-level/member declarations, directives and formal parameters sorted
  /// by code offset. Original objects are shared; collection does not resolve
  /// elements, infer types or modify the AST.
  @internal
  static SyntaxLocations collectSyntaxLocations(CompilationUnit unit) {
    final nodes = <({AstNode node, int depth})>[];
    final anchors = <AstNode>[];
    final tokens = <Token>[];
    void collect(AstNode node, int depth) {
      nodes.add((node: node, depth: depth));

      if (node is CompilationUnitMember || node is ClassMember || node is Directive || node is FormalParameter) {
        anchors.add(node);
      }

      for (final child in node.childEntities.whereType<AstNode>()) {
        collect(child, depth + 1);
      }
    }

    collect(unit, 0);

    for (Token? token = unit.firstCodeToken; token != null && !token.isEof; token = token.next) {
      if (!token.isSynthetic) {
        tokens.add(token);
      }
    }

    nodes.sort((left, right) {
      final offset = left.node.offset.compareTo(right.node.offset);
      return offset == 0 ? left.depth.compareTo(right.depth) : offset;
    });
    anchors.sort((left, right) => left.codeOffset.compareTo(right.codeOffset));
    return (nodes: List.unmodifiable(nodes), tokens: List.unmodifiable(tokens), anchors: List.unmodifiable(anchors));
  }
}
