import 'package:analyzer/dart/ast/ast.dart';
import 'package:heimdall_test/src/mapper/importer/reference_library_importer.dart';
import 'package:heimdall_test/src/util/analysis/dart_fragment_parser.dart';
import 'package:heimdall_test/src/util/analysis/type_parameter_substitution.dart';
import 'package:heimdall_test/src/util/extension/named_type_extension.dart';

/// An instantiated type that retains the source of its names and arguments.
final class TypeUse {
  /// Creates a type with already instantiated arguments and an origin.
  const TypeUse(this.name, this.arguments, this.nullable, this.source, {this.annotation, this.bindings = const {}, this.parameter, this.library});

  /// Creates a scoped type variable. Function signatures share this identity
  /// when comparing equivalent binders, regardless of their written names.
  TypeUse.forParameter(TypeParameter parameter, CompilationUnitMember source, Map<String, TypeUse> bindings, {ReferenceLibrary? library})
    : this(parameter.name.lexeme, const [], false, source, parameter: parameter, bindings: bindings, library: library);

  /// Parses a type name while retaining the declaration that resolves its names.
  factory TypeUse.parse(String text, CompilationUnitMember source, {ReferenceLibrary? library}) {
    if (!text.contains('(')) {
      final nominal = _NominalTypeParser(text, source, library);
      final type = nominal.parse();
      if (type != null && nominal.atEnd) {
        return type;
      }
    }
    final annotation = DartFragmentParser.typeAnnotation(text);
    if (annotation != null) {
      return TypeUse.fromAnnotation(annotation, source, library: library);
    }
    final value = text.trim();
    final nullable = value.endsWith('?');
    return TypeUse(nullable ? value.substring(0, value.length - 1) : value, const [], nullable, source, library: library);
  }

  /// Retains the original annotation rather than serializing and reparsing it.
  /// [fallback] is used for omitted parameter types and generic bounds.
  factory TypeUse.fromAnnotation(TypeAnnotation? annotation, CompilationUnitMember source, {String fallback = 'dynamic', ReferenceLibrary? library}) {
    if (annotation == null) {
      return TypeUse.parse(fallback, source, library: library);
    }
    final nullable = annotation.question != null;
    if (annotation is NamedType) {
      return TypeUse(
        annotation.referenceName,
        [
          for (final argument in annotation.typeArguments?.arguments ?? <TypeAnnotation>[])
            TypeUse.fromAnnotation(argument, source, library: library),
        ],
        nullable,
        source,
        annotation: annotation,
        library: library,
      );
    }
    final text = substituteTypeParameters(annotation, const {});
    return TypeUse(nullable ? text.substring(0, text.length - 1) : text, const [], nullable, source, annotation: annotation, library: library);
  }

  /// The type name before its generic arguments and outer nullability.
  final String name;

  /// Instantiated arguments, each retaining its own source scope.
  final List<TypeUse> arguments;

  /// Whether the type has an outer nullable suffix.
  final bool nullable;

  /// Declaration whose namespace resolves this type name.
  final CompilationUnitMember source;

  /// Consultation namespace owning [source], or null for project declarations.
  /// SDK syntax resolves here, while substituted arguments retain their origins.
  final ReferenceLibrary? library;

  /// Original syntax for structural comparisons of records and functions.
  final TypeAnnotation? annotation;

  /// Instantiations of free parameters in [annotation], with their own scopes.
  final Map<String, TypeUse> bindings;

  /// The declaration that identifies a bound function type variable.
  final TypeParameter? parameter;

  /// The textual type with its instantiated arguments and nullability.
  String get text => '$name${arguments.isEmpty ? '' : '<${arguments.map((item) => item.text).join(', ')}>'}${nullable ? '?' : ''}';

  /// Cycle-detection key that distinguishes equally named variables in scopes.
  String get comparisonKey =>
      '${identityHashCode(library ?? source)}:${parameter == null ? name : identityHashCode(parameter)}'
      '<${arguments.map((argument) => argument.comparisonKey).join(',')}>'
      '${nullable ? '?' : ''}'
      '${parameter != null || bindings.isEmpty ? '' : bindings.map((name, type) => MapEntry(name, type.comparisonKey))}';

  /// Changes outer nullability while retaining structural syntax and bindings.
  TypeUse withNullability(bool value) =>
      TypeUse(name, arguments, value, source, annotation: annotation, bindings: bindings, parameter: parameter, library: library);

  /// Applies generic bindings without changing labels or function-local binders.
  TypeUse substitute(Map<String, TypeUse> substitutions) {
    if (substitutions.isEmpty || parameter != null) {
      return this;
    }
    final bound = substitutions[name];
    if (bound != null && arguments.isEmpty && annotation is! RecordTypeAnnotation && annotation is! GenericFunctionType) {
      return bound.withNullability(nullable || bound.nullable);
    }
    final syntax = annotation;
    if (syntax is RecordTypeAnnotation || syntax is GenericFunctionType) {
      final composed = {
        ...substitutions,
        for (final entry in bindings.entries) entry.key: entry.value.substitute(substitutions),
      };
      final rendered = substituteTypeParameters(syntax!, composed.map((name, type) => MapEntry(name, type.text)));
      final name = syntax.question == null ? rendered : rendered.substring(0, rendered.length - 1);
      return TypeUse(name, const [], nullable, source, annotation: syntax, bindings: composed, library: library);
    }
    return TypeUse(
      name,
      arguments.map((argument) => argument.substitute(substitutions)).toList(),
      nullable,
      source,
      annotation: annotation,
      library: library,
    );
  }
}

// Nominal queries need only names, generic arguments and nullable suffixes.
// Keep these frequent comparisons independent of compiler parser allocation.
final class _NominalTypeParser {
  _NominalTypeParser(this.text, this.source, this.library);

  final String text;
  final CompilationUnitMember source;
  final ReferenceLibrary? library;
  var _offset = 0;

  bool get atEnd {
    _skipWhitespace();
    return _offset == text.length;
  }

  TypeUse? parse() {
    var name = _identifier();
    if (name == null) {
      return null;
    }
    if (_take('.')) {
      final identifier = _identifier();
      if (identifier == null) {
        return null;
      }
      name = '$name.$identifier';
    }
    final arguments = <TypeUse>[];
    if (_take('<')) {
      do {
        final argument = parse();
        if (argument == null) {
          return null;
        }
        arguments.add(argument);
      } while (_take(','));
      if (!_take('>')) {
        return null;
      }
    }
    return TypeUse(name, arguments, _take('?'), source, library: library);
  }

  String? _identifier() {
    _skipWhitespace();
    final start = _offset;
    while (_offset < text.length) {
      final code = text.codeUnitAt(_offset);
      final letter = code >= 65 && code <= 90 || code >= 97 && code <= 122 || code == 95 || code == 36 || code > 127;
      if (!letter && !(_offset > start && code >= 48 && code <= 57)) {
        break;
      }
      _offset++;
    }
    return start == _offset ? null : text.substring(start, _offset);
  }

  bool _take(String token) {
    _skipWhitespace();
    if (_offset == text.length || text[_offset] != token) {
      return false;
    }
    _offset++;
    return true;
  }

  void _skipWhitespace() {
    while (_offset < text.length && text[_offset].trim().isEmpty) {
      _offset++;
    }
  }
}
