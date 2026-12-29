import 'package:analyzer/dart/ast/ast.dart';
import 'package:meta/meta.dart';

/// Matches a query against the original parent tokens. Keeping names, punctuation
/// and their order distinguishes omitted returns, labels and named components.
@internal
final class WrittenType {
  WrittenType(String query) : _tokens = [for (final match in _token.allMatches(query)) match[0]!];

  // Keep identifiers intact while separating nested brackets and DSL markers.
  static final _token = RegExp(r'[^\s<>,.(){}\[\]?!]+|\S');
  final List<String> _tokens;

  // Patterns need the original spelling, including labels and whitespace.
  // Also expose the unqualified signature and the simple outer name.
  static bool matchesPattern(NamedType parent, String content, bool Function(String) test) {
    final text = content.substring(parent.offset, parent.end);
    if (test(text)) {
      return true;
    }
    if (parent.importPrefix != null && parent.typeArguments != null && test(content.substring(parent.name.offset, parent.end))) {
      return true;
    }
    return parent.name.lexeme != text && test(parent.name.lexeme);
  }

  bool matches(NamedType parent) {
    var index = 0;
    bool take(String token) {
      if (index == _tokens.length || _tokens[index] != token) {
        return false;
      }
      index++;
      return true;
    }

    // Only the outer prefix and the entire outer argument list are optional.
    if (_tokens.length > 1 && _tokens[1] == '.') {
      final prefix = parent.importPrefix;
      if (prefix == null || !take(prefix.name.lexeme) || !take('.')) {
        return false;
      }
    }
    if (!take(parent.name.lexeme)) {
      return false;
    }
    if (index < _tokens.length && _tokens[index] == '<') {
      final arguments = parent.typeArguments;
      if (arguments == null) {
        return false;
      }
      for (var token = arguments.beginToken; ;) {
        if (token.isSynthetic) {
          return false;
        }
        if (token.lexeme == '?') {
          // An unmarked query also accepts a written nullable type.
          take('?');
        } else if (!take(token.lexeme)) {
          return false;
        }
        if (identical(token, arguments.endToken)) {
          break;
        }
        if (take('!') && !_endsNonNullableType(arguments, token.end)) {
          return false;
        }
        final next = token.next;
        if (next == null || token.isEof) {
          return false;
        }
        token = next;
      }
    }
    take(parent.question == null ? '!' : '?');
    return index == _tokens.length;
  }

  // A bang can constrain a complete type, never a label, prefix or binder.
  static bool _endsNonNullableType(AstNode node, int end) {
    if (node is TypeAnnotation && node.end == end && node.question == null) {
      return true;
    }
    return node.childEntities.whereType<AstNode>().any(
      (child) => child.offset < end && end <= child.end && _endsNonNullableType(child, end),
    );
  }
}
