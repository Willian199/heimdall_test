import 'package:analyzer/dart/ast/ast.dart';
import 'package:heimdall_test/src/util/enum/type_query_nullability.dart';
import 'package:heimdall_test/src/util/enum/type_resolution.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

/// Matches a query against the original parent tokens. Keeping names, punctuation
/// and their order distinguishes omitted returns, labels and named components.
@internal
final class WrittenType {
  WrittenType(String query, {String? fromPackage}) : _tokens = [for (final match in _token.allMatches(query)) match[0]!] {
    TypeResolution.textual.checkPackage(fromPackage);
  }

  /// Compares type strings supplied to the lower-level assignability API.
  /// Only the outer import prefix and entire argument list may be omitted.
  static bool matchesUse(TypeUse actual, TypeUse expected, {String? fromPackage}) {
    TypeResolution.textual.checkPackage(fromPackage);
    bool matches(TypeUse value, TypeUse target, {required bool outer}) {
      final name = outer && !target.name.contains('.') ? value.name.split('.').last : value.name;
      if (name != target.name ||
          target.nullabilityConstraint == TypeQueryNullability.nonNullable && value.nullable ||
          target.nullable && !value.nullable) {
        return false;
      }
      if (outer && target.arguments.isEmpty) {
        return true;
      }
      return value.arguments.length == target.arguments.length &&
          value.arguments.indexed.every((entry) => matches(entry.$2, target.arguments[entry.$1], outer: false));
    }

    return matches(actual, expected, outer: true);
  }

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

  /// Omitted signature types have no written spelling to compare.
  bool matchesAnnotation(TypeAnnotation? annotation) {
    if (annotation == null) {
      return false;
    }
    var index = 0;
    bool take(String token) {
      if (index == _tokens.length || _tokens[index] != token) {
        return false;
      }
      index++;
      return true;
    }

    if (annotation is! NamedType) {
      return _matchesTokens(annotation, take) && index == _tokens.length;
    }

    // Only the outer prefix and the entire outer argument list are optional.
    if (_tokens.length > 1 && _tokens[1] == '.') {
      final prefix = annotation.importPrefix;
      if (prefix == null || !take(prefix.name.lexeme) || !take('.')) {
        return false;
      }
    }
    if (!take(annotation.name.lexeme)) {
      return false;
    }
    if (index < _tokens.length && _tokens[index] == '<') {
      final arguments = annotation.typeArguments;
      if (arguments == null || !_matchesTokens(arguments, take)) {
        return false;
      }
    }
    take(annotation.question == null ? '!' : '?');
    return index == _tokens.length;
  }

  static bool _matchesTokens(AstNode node, bool Function(String) take) {
    for (var token = node.beginToken; ;) {
      if (token.isSynthetic) {
        return false;
      }
      if (token.lexeme == '?') {
        // An unmarked query also accepts a written nullable type.
        take('?');
      } else if (!take(token.lexeme)) {
        return false;
      }
      if (identical(token, node.endToken)) {
        // The outer named type consumes the marker after its argument list.
        if (node is TypeAnnotation && node.question == null) {
          take('!');
        }
        return true;
      }
      if (take('!') && !_endsNonNullableType(node, token.end)) {
        return false;
      }
      final next = token.next;
      if (next == null || token.isEof) {
        return false;
      }
      token = next;
    }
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
