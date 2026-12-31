import 'package:analyzer/dart/ast/ast.dart';
import 'package:heimdall_test/src/mapper/model/reference_library.dart';
import 'package:heimdall_test/src/util/analysis/structural_type.dart';
import 'package:heimdall_test/src/util/analysis/type_filter.dart';
import 'package:heimdall_test/src/util/enum/type_query_nullability.dart';
import 'package:heimdall_test/src/util/extension/named_type_extension.dart';
import 'package:heimdall_test/src/util/extension/reference_library_extension.dart';
import 'package:heimdall_test/src/util/extension/type_syntax/named_type_extension.dart';

/// An instantiated type that retains the source of its names and arguments.
final class TypeUse {
  /// Creates a type with already instantiated arguments and an origin.
  const TypeUse({
    required this.name,
    required this.source,
    this.arguments = const [],
    this.nullable = false,
    this.annotation,
    this.excludesNull = false,
    this.bindings = const {},
    this.parameter,
    this.library,
    this.function,
    this.isQuery = false,
    this.nullabilityConstraint,
    this.recordShape,
  });

  /// Creates a scoped type variable. Function signatures share this identity
  /// when comparing equivalent binders, regardless of their written names.
  TypeUse.forParameter({
    required TypeParameter parameter,
    required CompilationUnitMember source,
    Map<String, TypeUse> bindings = const {},
    ReferenceLibrary? library,
  }) : this(name: parameter.name.lexeme, source: source, parameter: parameter, bindings: bindings, library: library);

  /// Preserves each field's original namespace when synthesizing a record.
  factory TypeUse.record({required List<(String?, TypeUse)> fields, required CompilationUnitMember source, ReferenceLibrary? library}) {
    final record = RecordShape(
      [
        for (final (label, type) in fields)
          if (label == null) type,
      ],
      {for (final (label, type) in fields) ?label: type},
    );
    return TypeUse(name: record.text, source: source, library: library, recordShape: record);
  }

  /// Reads a type spelling supplied by a caller. Source types use [TypeUse.fromAnnotation].
  factory TypeUse.parse({required String text, required CompilationUnitMember source, ReferenceLibrary? library}) =>
      TypeFilter(text, source, library).read() ?? TypeUse(name: text.trim(), source: source, library: library);

  /// Interprets only the DSL's type grammar and per-node nullability markers.
  factory TypeUse.query({required String text, required CompilationUnitMember source, ReferenceLibrary? library}) =>
      TypeFilter(text, source, library, query: true).read() ??
      TypeUse(name: text, source: source, library: library, isQuery: true, nullabilityConstraint: TypeQueryNullability.any);

  /// An omitted upper bound admits null, unlike an omitted value annotation.
  factory TypeUse.upperBound({required TypeParameter parameter, required CompilationUnitMember source, ReferenceLibrary? library}) =>
      parameter.bound == null
      ? TypeUse(name: 'Object', nullable: true, source: source, library: library)
      : TypeUse.fromAnnotation(annotation: parameter.bound, source: source, library: library);

  /// Builds the scoped representation directly from the imported syntax.
  factory TypeUse.fromAnnotation({required TypeAnnotation? annotation, required CompilationUnitMember source, ReferenceLibrary? library}) {
    TypeUse component(TypeAnnotation? child) => TypeUse.fromAnnotation(annotation: child, source: source, library: library);
    final nullable = annotation?.question != null;
    switch (annotation) {
      case null:
        return TypeUse(name: 'dynamic', source: source, library: library);
      case NamedType():
        return TypeUse(
          name: annotation.referenceName,
          arguments: [for (final argument in annotation.typeArguments?.arguments ?? <TypeAnnotation>[]) component(argument)],
          nullable: nullable,
          source: source,
          annotation: annotation,
          library: library,
        );
      case RecordTypeAnnotation():
        final shape = RecordShape(
          [for (final field in annotation.positionalFields) component(field.type)],
          {for (final field in annotation.namedFields?.fields ?? <RecordTypeAnnotationNamedField>[]) field.name.lexeme: component(field.type)},
        );
        return TypeUse(name: shape.text, nullable: nullable, source: source, annotation: annotation, library: library, recordShape: shape);
      case GenericFunctionType():
        return TypeUse.callable(
          returns: component(annotation.returnType),
          parameters: annotation.parameters,
          source: source,
          library: library,
          typeParameters: annotation.typeParameters,
          annotation: annotation,
          nullable: nullable,
        );
    }
  }

  /// Keeps the original formal parameters for calls, including legacy typedefs.
  factory TypeUse.callable({
    required TypeUse returns,
    required FormalParameterList? parameters,
    required CompilationUnitMember source,
    ReferenceLibrary? library,
    TypeParameterList? typeParameters,
    GenericFunctionType? annotation,
    List<TypeUse>? parameterTypes,
    bool nullable = false,
  }) {
    TypeUse written(FormalParameter formal) {
      final type = TypeUse.fromAnnotation(annotation: formal.type, source: source, library: library);
      final suffix = formal.functionTypedSuffix;
      return suffix == null
          ? type
          : TypeUse.callable(
              returns: type,
              parameters: suffix.formalParameters,
              source: source,
              library: library,
              typeParameters: suffix.typeParameters,
              nullable: suffix.question != null,
            );
    }

    final signature = FunctionTypeUse(
      returns,
      [
        for (final (i, formal) in (parameters?.parameters ?? <FormalParameter>[]).indexed)
          (
            type: parameterTypes?[i] ?? written(formal),
            name: formal.isNamed ? formal.name?.lexeme : null,
            required: formal.isRequiredNamed || formal.isRequiredPositional,
          ),
      ],
      [
        for (final formal in typeParameters?.typeParameters ?? <TypeParameter>[])
          (
            name: formal.name.lexeme,
            bound: formal.bound == null ? null : TypeUse.fromAnnotation(annotation: formal.bound, source: source, library: library),
            declaration: formal,
          ),
      ],
      parameters: parameters,
    );
    return TypeUse(name: signature.text, nullable: nullable, source: source, annotation: annotation, library: library, function: signature);
  }

  /// The type name before its generic arguments and outer nullability.
  final String name;

  /// Instantiated arguments, each retaining its own source scope.
  final List<TypeUse> arguments;

  /// Whether the type has an outer nullable suffix.
  final bool nullable;

  /// A postfix assertion narrows this result, even after replacing a binder
  /// with a nullable argument. Nested arguments keep their own nullability.
  final bool excludesNull;

  /// Whether this node belongs to a DSL query instead of a source type.
  final bool isQuery;

  /// The query's outer marker; null means already checked during traversal.
  final TypeQueryNullability? nullabilityConstraint;

  /// Positional and named components of a record, if present.
  final RecordShape? recordShape;

  /// Whether the type is defined by components instead of a nominal declaration.
  bool get isStructural => recordShape != null || function != null;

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

  /// The binder supplied by substitution or by the original lexical scope.
  TypeParameter? get lexicalParameter => parameter ?? (annotation is NamedType ? (annotation! as NamedType).lexicalTypeParameter : null);

  /// Signature of a written or inferred callable.
  final FunctionTypeUse? function;

  /// The textual type with its instantiated arguments and nullability.
  String get text {
    final typeArguments = arguments.isEmpty ? '' : '<${arguments.map((argument) => argument.text).join(', ')}>';
    final nullability = nullable ? '?' : '';
    return '$name$typeArguments$nullability';
  }

  /// Cycle-detection key that distinguishes equally named variables in scopes.
  String get comparisonKey {
    final scope = library?.syntaxIdentity(source).hashCode ?? identityHashCode(source);
    final identity = parameter == null ? name : library?.syntaxIdentity(parameter!).hashCode ?? identityHashCode(parameter);
    final typeArguments = arguments.map((argument) => argument.comparisonKey).join(',');
    final nullability = nullable
        ? '?'
        : excludesNull
        ? '!'
        : '';
    final freeBindings = _bindingKey();

    return '$scope:$identity<$typeArguments>$nullability$freeBindings${isQuery ? ':$nullabilityConstraint' : ''}';
  }

  String _bindingKey() {
    if (parameter != null || bindings.isEmpty) {
      return '';
    }

    final entries = bindings.entries.map((entry) => '${entry.key}: ${entry.value.comparisonKey}');

    return '{${entries.join(', ')}}';
  }

  /// Changes outer nullability while retaining structural syntax and bindings.
  TypeUse withNullability({required bool nullable}) => _withNullability(nullable: nullable, excluded: excludesNull && !nullable);

  /// Removes null from the outer result without rewriting its declaration.
  TypeUse withoutNull() => _withNullability(nullable: false, excluded: true);

  TypeUse _withNullability({required bool nullable, required bool excluded}) {
    // Forwarding a generic argument unchanged preserves its scope identity.
    if (nullable == this.nullable && excluded == excludesNull) {
      return this;
    }
    return TypeUse(
      name: name,
      arguments: arguments,
      nullable: nullable,
      source: source,
      excludesNull: excluded,
      annotation: annotation,
      bindings: bindings,
      parameter: parameter,
      library: library,
      function: function,
      isQuery: isQuery,
      nullabilityConstraint: nullabilityConstraint,
      recordShape: recordShape,
    );
  }

  /// Changes only the outer query constraint, retaining nested query nodes.
  TypeUse withQueryConstraint({required TypeQueryNullability? constraint}) => TypeUse(
    name: name,
    arguments: arguments,
    nullable: nullable,
    source: source,
    excludesNull: excludesNull,
    annotation: annotation,
    bindings: bindings,
    parameter: parameter,
    library: library,
    function: function,
    isQuery: true,
    nullabilityConstraint: constraint,
    recordShape: recordShape,
  );

  /// Applies a query's default marker recursively to an alias definition.
  TypeUse asQuery() => mapComponents(
    transform: (type) => type.asQuery(),
  ).withQueryConstraint(constraint: nullable ? TypeQueryNullability.nullable : TypeQueryNullability.any);

  /// Changes only child types, preserving names, labels and source ownership.
  TypeUse mapComponents({required TypeUse Function(TypeUse) transform, Map<String, TypeUse>? context}) {
    final record = recordShape?.map(transform);
    final signature = function?.map(transform);
    return TypeUse(
      name: record?.text ?? signature?.text ?? name,
      arguments: arguments.isEmpty ? const [] : arguments.map(transform).toList(),
      nullable: nullable,
      source: source,
      excludesNull: excludesNull,
      annotation: annotation,
      bindings: context ?? bindings,
      parameter: parameter,
      library: library,
      function: signature,
      recordShape: record,
      isQuery: isQuery,
      nullabilityConstraint: nullabilityConstraint,
    );
  }

  /// Applies generic bindings without changing labels or function-local binders.
  TypeUse substitute({required Map<String, TypeUse> substitutions}) {
    if (substitutions.isEmpty || parameter != null) {
      return this;
    }
    if (!isStructural && arguments.isEmpty) {
      final bound = substitutions[name];
      if (bound == null) {
        return this;
      }
      final substituted = excludesNull ? bound.withoutNull() : bound.withNullability(nullable: nullable || bound.nullable);
      return isQuery
          ? substituted.withQueryConstraint(
              constraint: nullabilityConstraint == TypeQueryNullability.any
                  ? bound.nullabilityConstraint ?? TypeQueryNullability.any
                  : nullabilityConstraint,
            )
          : substituted;
    }
    if (function == null) {
      return mapComponents(transform: (type) => type.substitute(substitutions: substitutions));
    }
    final visible = {...substitutions};
    for (final binder in function!.binders) {
      visible.remove(binder.name);
    }
    if (visible.isEmpty) {
      return this;
    }
    return mapComponents(
      transform: (type) => type.substitute(substitutions: visible),
      context: {
        ...visible,
        for (final entry in bindings.entries) entry.key: entry.value.substitute(substitutions: visible),
      },
    );
  }
}
