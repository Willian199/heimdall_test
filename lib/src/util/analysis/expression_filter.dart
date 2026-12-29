import 'package:analyzer/dart/ast/ast.dart';
import 'package:meta/meta.dart';

/// A rule's non-trivia spans. Token boundaries come from the candidate AST:
/// a gap in the filter can only occur between two complete source tokens.
@internal
final class ExpressionFilter {
  ExpressionFilter(String source) : _spans = _ExpressionSpans(source).read();

  final List<String> _spans;

  bool matches(AstNode node) {
    var span = 0;
    var offset = 0;
    for (var token = node.beginToken; ;) {
      if (span == _spans.length || !_spans[span].startsWith(token.lexeme, offset)) {
        return false;
      }
      offset += token.lexeme.length;
      if (offset == _spans[span].length) {
        span++;
        offset = 0;
      }
      if (identical(token, node.endToken)) {
        return span == _spans.length;
      }
      final next = token.next;
      if (next == null || token.isEof) {
        return false;
      }
      token = next;
    }
  }
}

final class _ExpressionSpans {
  _ExpressionSpans(this.source);

  final String source;
  final _spans = <String>[];
  int _start = 0;
  int _offset = 0;

  Never _invalid() => throw ArgumentError.value(source, 'expression', 'Expected a single Dart expression');

  List<String> read() {
    _code();
    _emit();
    if (_spans.isEmpty) {
      _invalid();
    }
    final last = _spans.last;
    if ('+-*/%&|^~=.:?,<'.contains(last[last.length - 1]) && !last.endsWith('++') && !last.endsWith('--')) {
      _invalid();
    }
    return _spans;
  }

  void _emit() {
    if (_offset > _start) {
      _spans.add(source.substring(_start, _offset));
    }
  }

  void _code([String? end]) {
    const pairs = {'(': ')', '{': '}', '[': ']'};
    while (_offset < source.length) {
      final char = source[_offset];
      if (char == end) {
        _offset++;
        return;
      }
      if (char.trim().isEmpty || source.startsWith('//', _offset) || source.startsWith('/*', _offset)) {
        _emit();
        if (char != '/') {
          _offset++;
        } else if (source.startsWith('//', _offset)) {
          final newline = source.indexOf('\n', _offset);
          _offset = newline < 0 ? source.length : newline;
        } else {
          _comment();
        }
        _start = _offset;
      } else if (char == '"' || char == "'") {
        _literal(char);
      } else if (pairs[char] case final close?) {
        _offset++;
        _code(close);
      } else if (')]}'.contains(char) || char == ';' && end != '}') {
        _invalid();
      } else {
        _offset++;
      }
    }
    if (end != null) {
      _invalid();
    }
  }

  void _comment() {
    _offset += 2;
    var depth = 1;
    while (depth > 0) {
      if (_offset >= source.length) {
        _invalid();
      }
      if (source.startsWith('*/', _offset)) {
        depth--;
        _offset += 2;
      } else if (source.startsWith('/*', _offset)) {
        depth++;
        _offset += 2;
      } else {
        _offset++;
      }
    }
  }

  void _literal(String quote) {
    final raw = _offset > 0 && source[_offset - 1] == 'r';
    final delimiter = source.startsWith(quote * 3, _offset) ? quote * 3 : quote;
    _offset += delimiter.length;
    while (_offset < source.length) {
      if (source.startsWith(delimiter, _offset)) {
        _offset += delimiter.length;
        return;
      }
      if (!raw && source[_offset] == r'\') {
        _offset += 2;
      } else if (!raw && source.startsWith(r'${', _offset)) {
        _offset += 2;
        _code('}');
      } else if (delimiter.length == 1 && source[_offset] == '\n') {
        _invalid();
      } else {
        _offset++;
      }
    }
    _invalid();
  }
}
