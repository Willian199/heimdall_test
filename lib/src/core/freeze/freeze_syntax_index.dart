import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:heimdall_test/src/util/extension/ast_node_extension.dart';
import 'package:meta/meta.dart';

/// Indexes syntax once per file; location lookup is binary search plus ancestry.
@internal
final class FreezeSyntaxIndex {
  FreezeSyntaxIndex(CompilationUnit unit) {
    void collect(AstNode node, int depth) {
      _nodes.add((node: node, depth: depth));
      if (_isDeclaration(node) || node is FormalParameter) {
        _anchors.add(node);
      }
      for (final child in node.childEntities.whereType<AstNode>()) {
        collect(child, depth + 1);
      }
    }

    collect(unit, 0);
    for (Token? token = unit.firstCodeToken; token != null && !token.isEof; token = token.next) {
      if (!token.isSynthetic) {
        _tokens.add(token);
      }
    }

    _nodes.sort((left, right) {
      final offset = left.node.offset.compareTo(right.node.offset);
      return offset == 0 ? left.depth.compareTo(right.depth) : offset;
    });
    _anchors.sort((left, right) => left.codeOffset.compareTo(right.codeOffset));
  }

  final _nodes = <({AstNode node, int depth})>[];
  final _tokens = <Token>[];
  final _anchors = <AstNode>[];

  AstNode? onLine(int start, int end) {
    // A line-only diagnostic cannot identify which of several declarations
    // owns the finding. Guessing the first one can merge unrelated violations.
    AstNode? candidate;
    FormalParameter? parameter;
    var ambiguousParameters = false;
    for (var index = _lowerBound(start); index < _anchors.length; index++) {
      final node = _anchors[index];
      if (node.codeOffset >= end) {
        break;
      }

      if (node is CompilationUnitMember || node is ClassMember || node is Directive) {
        if (candidate != null) {
          return null;
        }
        candidate = node;
      } else if (node is FormalParameter) {
        ambiguousParameters = ambiguousParameters || parameter != null;
        parameter = node;
      }
    }

    if (candidate != null) {
      return at(candidate.codeOffset);
    }

    // A single parameter on its own line is sufficient source context even
    // when a native diagnostic supplies no column. Keep ambiguous lines strict.
    return ambiguousParameters ? null : parameter;
  }

  int _lowerBound(int offset) {
    var low = 0;
    var high = _anchors.length;
    while (low < high) {
      final middle = (low + high) ~/ 2;
      if (_anchors[middle].codeOffset < offset) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }

    return low;
  }

  AstNode? at(int offset) {
    if (!_containsTokenAt(offset)) {
      return null;
    }

    var node = _nodeAt(offset);

    // Declaration starts exclude documentation and metadata, even though their
    // AST offsets may still point at the beginning of the documentation.
    for (var parent = node?.parent; parent != null && parent.codeOffset == offset; parent = parent.parent) {
      if (_isDeclaration(parent) || _isExpression(parent)) {
        node = parent;
      }
    }

    for (var parent = node; parent != null; parent = parent.parent) {
      if (parent is Directive) {
        return parent;
      }
    }

    while (node != null && node is! CompilationUnit) {
      if (_isIdentityNode(node)) {
        return node;
      }

      node = node.parent;
    }

    return null;
  }

  bool _containsTokenAt(int offset) {
    var tokenLow = 0;
    var tokenHigh = _tokens.length;
    while (tokenLow < tokenHigh) {
      final middle = (tokenLow + tokenHigh) ~/ 2;
      if (_tokens[middle].offset <= offset) {
        tokenLow = middle + 1;
      } else {
        tokenHigh = middle;
      }
    }

    return tokenLow > 0 && _tokens[tokenLow - 1].end > offset;
  }

  AstNode? _nodeAt(int offset) {
    var low = 0;
    var high = _nodes.length;
    while (low < high) {
      final middle = (low + high) ~/ 2;
      if (_nodes[middle].node.offset <= offset) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    var node = low == 0 ? null : _nodes[low - 1].node;
    while (node != null && (node.offset > offset || node.end <= offset)) {
      node = node.parent;
    }

    return node;
  }

  static bool _isDeclaration(AstNode node) => node is CompilationUnitMember || node is ClassMember || node is Directive;

  static bool _isExpression(AstNode node) => node is Expression && node is! SimpleIdentifier;

  static bool _isIdentityNode(AstNode node) =>
      _isDeclaration(node) ||
      _isExpression(node) ||
      node is VariableDeclaration ||
      node is Statement ||
      node is FormalParameter ||
      node is TypeAnnotation;
}
