import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart' show Keyword;
import 'package:heimdall_test/src/mapper/model/reference_library.dart';
import 'package:heimdall_test/src/util/analysis/structural_type.dart';
import 'package:heimdall_test/src/util/enum/type_query_nullability.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

/// Reads only type filters. No compilation unit or synthetic tokens are built.
/// A marker belongs to the immediately preceding type, including nested inputs.
@internal
final class TypeFilter {
  TypeFilter(this._text, this._source, this._library, {this.query = false});

  final String _text;
  final CompilationUnitMember _source;
  final ReferenceLibrary? _library;
  final bool query;
  int _offset = 0;

  TypeUse? read() {
    final type = _type();
    _skipWhitespace();
    return _offset == _text.length ? type : null;
  }

  TypeUse? _type() {
    var type = _take('(') ? _record() : _nominal();
    while (type != null && _word(Keyword.FUNCTION.lexeme)) {
      type = _function(type);
    }
    return type;
  }

  TypeUse _marked(String name, List<TypeUse> arguments, {RecordShape? record, FunctionTypeUse? function}) {
    final nullable = _take('?');
    final constraint = nullable
        ? TypeQueryNullability.nullable
        : query && _take('!')
        ? TypeQueryNullability.nonNullable
        : TypeQueryNullability.any;
    return TypeUse(
      name: name,
      arguments: arguments,
      nullable: nullable,
      source: _source,
      library: _library,
      isQuery: query,
      nullabilityConstraint: query ? constraint : null,
      recordShape: record,
      function: function,
    );
  }

  TypeUse? _nominal() {
    var name = _identifier();
    if (name == null) {
      return null;
    }
    if (name == Keyword.FUNCTION.lexeme && (_at('(') || _at('<'))) {
      return _function(_marked('dynamic', const []));
    }
    if (_take('.')) {
      final local = _identifier();
      if (local == null) {
        return null;
      }
      name = '$name.$local';
    }
    if (!_take('<')) {
      return _marked(name, const []);
    }
    final arguments = <TypeUse>[];
    do {
      final argument = _type();
      if (argument == null) {
        return null;
      }
      arguments.add(argument);
    } while (_take(','));
    return _take('>') ? _marked(name, arguments) : null;
  }

  TypeUse? _record() {
    final positional = <TypeUse>[];
    final named = <String, TypeUse>{};
    while (!_take(')')) {
      if (_take('{')) {
        do {
          final type = _type();
          final name = _identifier();
          if (type == null || name == null || named.containsKey(name)) {
            return null;
          }
          named[name] = type;
        } while (_take(',') && !_at('}'));
        if (!_take('}')) {
          return null;
        }
        _take(',');
        if (!_take(')')) {
          return null;
        }
        break;
      }
      final type = _type();
      if (type == null) {
        return null;
      }
      positional.add(type);
      _identifier(); // Positional documentation labels do not affect identity.
      if (!_take(',')) {
        if (positional.length == 1 || !_take(')')) {
          return null;
        }
        break;
      }
    }
    final shape = RecordShape(positional, named);
    return _marked(shape.text, const [], record: shape);
  }

  TypeUse? _function(TypeUse returns) {
    final binders = <FunctionBinder>[];
    if (_take('<')) {
      do {
        final name = _identifier();
        if (name == null || binders.any((binder) => binder.name == name)) {
          return null;
        }
        final bounded = _word('extends');
        final bound = bounded ? _type() : null;
        if (bounded && bound == null) {
          return null;
        }
        binders.add((name: name, bound: bound, declaration: null));
      } while (_take(','));
      if (!_take('>')) {
        return null;
      }
    }
    if (!_take('(')) {
      return null;
    }
    final inputs = <FunctionInput>[];
    while (!_take(')')) {
      final named = _take('{');
      final optional = named || _take('[');
      final close = named ? '}' : ']';
      do {
        final required = !optional || named && _word('required');
        final type = _type();
        final label = _identifier();
        if (type == null || named && (label == null || inputs.any((input) => input.name == label))) {
          return null;
        }
        inputs.add((type: type, name: named ? label : null, required: required));
      } while (optional && _take(',') && !_at(close));
      if (optional && !_take(close)) {
        return null;
      }
      final more = _take(',');
      if (optional || !more) {
        if (!_take(')')) {
          return null;
        }
        break;
      }
    }
    final signature = FunctionTypeUse(returns, inputs, binders);
    return _marked(signature.text, const [], function: signature);
  }

  bool _word(String word) {
    if (!_at(word)) {
      return false;
    }
    final start = _offset;
    if (_identifier() == word) {
      return true;
    }
    _offset = start;
    return false;
  }

  String? _identifier() {
    _skipWhitespace();
    final start = _offset;
    while (_offset < _text.length) {
      final code = _text.codeUnitAt(_offset);
      final allowed = switch (code) {
        >= 65 && <= 90 || >= 97 && <= 122 || 95 || 36 => true,
        >= 48 && <= 57 => _offset > start,
        _ => code > 127,
      };
      if (!allowed) {
        break;
      }
      _offset++;
    }
    return start == _offset ? null : _text.substring(start, _offset);
  }

  bool _at(String token) {
    _skipWhitespace();
    return _text.startsWith(token, _offset);
  }

  bool _take(String token) {
    if (!_at(token)) {
      return false;
    }
    _offset += token.length;
    return true;
  }

  void _skipWhitespace() {
    while (_offset < _text.length && _text.codeUnitAt(_offset) <= 32) {
      _offset++;
    }
  }
}
