import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/library/signatures/generic_argument_collector.dart';
import 'package:heimdall_test/src/library/signatures/sdk_value.dart';
import 'package:heimdall_test/src/library/signatures/signature_value_lookup.dart';
import 'package:heimdall_test/src/util/analysis/type_relations.dart';
import 'package:meta/meta.dart';

abstract final class _RegexPatterns {
  static final whitespace = RegExp(r'\s+');
}

/// Normalized key used to compare ignored types.
@internal
String signatureTypeKey(String type) {
  final key = type.replaceAll(_RegexPatterns.whitespace, '');

  return key.endsWith('?') ? key.substring(0, key.length - 1) : key;
}

/// Wildcards have no public signature to expose.
@internal
bool isSignatureWildcard(FormalParameter parameter) => parameter.name?.lexeme == '_';

/// Type parameters, bounds and aliases are scoped to one public declaration.
/// Nested calls restore both the inferred status and its direct dynamic origin.
@internal
abstract class SignatureTypeInference {
  SignatureTypeInference(
    this.project,
    HeimdallDeclaration subject,
    this.ignoredTypeKeys,
    Set<String> externalGenericTypeNames,
  ) : _externalGenericTypeNames = externalGenericTypeNames,
      valueLookup = SignatureValueLookup(project, subject);

  final SignatureValueLookup valueLookup;

  final HeimdallProject project;
  final Set<String> ignoredTypeKeys;
  final Set<String> _externalGenericTypeNames;

  ReferenceTypeLookup get _referenceTypes => project.referenceTypes;

  MixinTypeInference get _mixinTypes => MixinTypeInference(project);

  ReferenceSignatureQueries get referenceSignatures => ReferenceSignatureQueries(_referenceTypes, _referenceAnnotationStatus);

  final _referenceActive = <ReferenceTypeDeclaration>{};

  bool isIgnoredType(TypeAnnotation type) {
    if (ignoredTypeKeys.isEmpty) {
      return false;
    }

    final key = signatureTypeKey(type.toSource());

    if (ignoredTypeKeys.contains(key)) {
      return true;
    }

    if (type is! NamedType) {
      return false;
    }

    final prefix = type.importPrefix?.name.lexeme;
    final name = prefix == null ? type.name.lexeme : '$prefix.${type.name.lexeme}';

    return ignoredTypeKeys.contains(name);
  }

  final Set<AstNode> activeDeclarations = {};
  Map<TypeParameter, DynamicStatus> _bindings = {};
  Map<TypeParameter, bool?> _directDynamicBindings = {};
  bool _nonNullableTypes = false;

  bool get nonNullableTypes => _nonNullableTypes;

  T withNonNullableTypes<T>(bool nonNullable, T Function() inspect) {
    final previous = nonNullableTypes;
    _nonNullableTypes = nonNullable;

    try {
      return inspect();
    } finally {
      _nonNullableTypes = previous;
    }
  }

  DynamicStatus expressionStatus(Expression expression, CompilationUnitMember origin);

  DynamicStatus parameterStatus(FormalParameter parameter, CompilationUnitMember origin, {ClassMember? member, HeimdallDeclaration? owner});

  Iterable<DynamicStatus> _functionComponents(GenericFunctionType type, CompilationUnitMember origin) sync* {
    yield type.returnType == null ? DynamicStatus.dynamicType : typeStatus(type.returnType, origin);
    for (final parameter in type.parameters.parameters) {
      yield parameterStatus(parameter, origin);
    }
    for (final parameter in type.typeParameters?.typeParameters ?? <TypeParameter>[]) {
      if (parameter.bound != null) {
        yield typeStatus(parameter.bound, origin);
      }
    }
  }

  DynamicStatus typeStatus(TypeAnnotation? type, CompilationUnitMember origin, {bool? nonNullable}) {
    if (nonNullable != null) {
      return withNonNullableTypes(nonNullable, () => typeStatus(type, origin));
    }

    if (type == null) {
      return DynamicStatus.unknown;
    }

    if (isIgnoredType(type)) {
      return DynamicStatus.known;
    }

    if (type is RecordTypeAnnotation) {
      return combineStatuses([
        for (final field in type.positionalFields) typeStatus(field.type, origin, nonNullable: false),
        for (final field in type.namedFields?.fields ?? <RecordTypeAnnotationNamedField>[]) typeStatus(field.type, origin, nonNullable: false),
      ]);
    }

    if (type is GenericFunctionType) {
      return withNonNullableTypes(false, () => combineStatuses(_functionComponents(type, origin)));
    }

    if (type is! NamedType) {
      return DynamicStatus.unknown;
    }

    if (type.importPrefix == null && type.name.lexeme == 'dynamic') {
      return nonNullableTypes ? DynamicStatus.known : DynamicStatus.dynamicType;
    }

    final arguments = type.typeArguments?.arguments;
    final argumentStatuses = arguments?.map((argument) => typeStatus(argument, origin, nonNullable: false)).toList();
    final argumentStatus = combineStatuses(argumentStatuses ?? const []);

    if (argumentStatus == DynamicStatus.dynamicType) {
      return argumentStatus;
    }

    final parameter = type.lexicalTypeParameter;

    if (parameter != null) {
      final status = _bindings[parameter] ?? DynamicStatus.known;

      if (nonNullableTypes && status == DynamicStatus.dynamicType) {
        return switch (_directDynamicBindings[parameter]) {
          true => DynamicStatus.known,
          false => DynamicStatus.dynamicType,
          null => DynamicStatus.unknown,
        };
      }

      return status;
    }

    final declarations = _referenceTypes.visible(origin, type.name.lexeme, prefix: type.importPrefix?.name.lexeme);

    if (declarations.isEmpty) {
      final name = type.name.lexeme;
      final prefix = type.importPrefix?.name.lexeme;
      final recognized = _externalGenericTypeNames.contains(name) || (prefix != null && _externalGenericTypeNames.contains('$prefix.$name'));

      return arguments == null && recognized ? DynamicStatus.dynamicType : DynamicStatus.unknown;
    }

    return combineStatuses(
      declarations.map((reference) {
        final inferred = mixinArgumentStatuses(type, origin, reference);

        if (reference.library != null) {
          return _referenceDeclarationStatus(reference, inferred?.statuses ?? argumentStatuses);
        }

        return _localDeclarationStatus(
          _localModel(reference),
          arguments,
          origin,
          inferred: inferred,
          argumentStatuses: argumentStatuses,
        );
      }),
    );
  }

  ({List<DynamicStatus> statuses, List<bool?> roots})? mixinArgumentStatuses(
    NamedType type,
    CompilationUnitMember origin,
    ReferenceTypeDeclaration reference,
  ) {
    if (type.typeArguments != null || type.parent is! WithClause) {
      return null;
    }

    final arguments = _mixinTypes.argumentsFor(type, ReferenceTypeDeclaration(declaration: origin), reference);
    final active = <MixinTypeArgument>{};

    DynamicStatus statusOf(MixinTypeArgument? argument) {
      if (argument == null || !active.add(argument)) {
        return DynamicStatus.unknown;
      }

      try {
        if (argument.type == null) {
          return DynamicStatus.dynamicType;
        }

        final used = TypeRelations.referencedParameters(argument.type, source: argument.origin.declaration).toSet();
        final entries = argument.bindings.entries.where((entry) => used.contains(entry.key));
        final bindings = {for (final entry in entries) entry.key: statusOf(entry.value)};
        final roots = {for (final entry in entries) entry.key: _mixinTypes.isDynamic(entry.value, _directDynamicBindings)};
        final previous = _bindings;
        final previousRoots = _directDynamicBindings;
        _bindings = {...previous, ...bindings};
        _directDynamicBindings = {...previousRoots, ...roots};

        try {
          return argument.origin.library == null
              ? typeStatus(argument.type, argument.origin.declaration, nonNullable: false)
              : withNonNullableTypes(
                  false,
                  () => _referenceAnnotationStatus(argument.type, argument.origin, (name) {
                    final parameter = argument.origin.declaration.declaredTypeParameterNamed(name);

                    return bindings[parameter] ?? DynamicStatus.unknown;
                  }),
                );
        } finally {
          _bindings = previous;
          _directDynamicBindings = previousRoots;
        }
      } finally {
        active.remove(argument);
      }
    }

    return (
      statuses: arguments.map(statusOf).toList(),
      roots: arguments.map((argument) => _mixinTypes.isDynamic(argument, _directDynamicBindings)).toList(),
    );
  }

  DynamicStatus _localDeclarationStatus(
    HeimdallDeclaration model,
    List<TypeAnnotation>? arguments,
    CompilationUnitMember origin, {
    ({List<DynamicStatus> statuses, List<bool?> roots})? inferred,
    List<DynamicStatus>? argumentStatuses,
  }) {
    final declaration = model.node;

    if (!activeDeclarations.add(declaration)) {
      return DynamicStatus.unknown;
    }

    try {
      return withBindings(
        model,
        arguments,
        origin,
        () {
          if (declaration is GenericTypeAlias) {
            return typeStatus(declaration.type, declaration);
          }

          if (declaration is FunctionTypeAlias) {
            return combineStatuses([
              if (declaration.returnType == null) DynamicStatus.dynamicType else typeStatus(declaration.returnType, declaration),
              for (final parameter in declaration.parameters.parameters) parameterStatus(parameter, declaration),
            ]);
          }

          final parameters = model.declaredTypeParameters;

          return combineStatuses(parameters.map((parameter) => _bindings[parameter] ?? DynamicStatus.unknown));
        },
        inferred: inferred,
        argumentStatuses: argumentStatuses,
      );
    } finally {
      activeDeclarations.remove(declaration);
    }
  }

  DynamicStatus _referenceDeclarationStatus(ReferenceTypeDeclaration reference, List<DynamicStatus>? arguments) {
    if (!_referenceActive.add(reference)) {
      return DynamicStatus.unknown;
    }

    try {
      final defaultFor = referenceSignatures.bindingsFor(reference, arguments);
      final declaration = reference.declaration;

      if (declaration is GenericTypeAlias) {
        return _referenceAnnotationStatus(declaration.type, reference, defaultFor);
      }

      if (declaration is FunctionTypeAlias) {
        return combineStatuses([
          _referenceAnnotationStatus(declaration.returnType, reference, defaultFor),
          for (final parameter in declaration.parameters.parameters) _referenceAnnotationStatus(parameter.type, reference, defaultFor),
        ]);
      }

      return combineStatuses([for (final parameter in reference.declaredTypeParameters) defaultFor(parameter.name.lexeme)]);
    } finally {
      _referenceActive.remove(reference);
    }
  }

  DynamicStatus _referenceAnnotationStatus(
    TypeAnnotation? type,
    ReferenceTypeDeclaration reference,
    DynamicStatus Function(String) binding,
  ) {
    if (type == null) {
      return DynamicStatus.dynamicType;
    }

    if (isIgnoredType(type)) {
      return DynamicStatus.known;
    }

    if (type is GenericFunctionType) {
      final parameters = {for (final parameter in type.typeParameters?.typeParameters ?? <TypeParameter>[]) parameter.name.lexeme};
      DynamicStatus nested(String name) => parameters.contains(name) ? DynamicStatus.known : binding(name);
      return combineStatuses([
        _referenceAnnotationStatus(type.returnType, reference, nested),
        for (final parameter in type.parameters.parameters) _referenceAnnotationStatus(parameter.type, reference, nested),
        for (final parameter in type.typeParameters?.typeParameters ?? <TypeParameter>[])
          if (parameter.bound != null) _referenceAnnotationStatus(parameter.bound, reference, nested),
      ]);
    }

    if (type is RecordTypeAnnotation) {
      return combineStatuses([
        for (final field in type.positionalFields) _referenceAnnotationStatus(field.type, reference, binding),
        for (final field in type.namedFields?.fields ?? <RecordTypeAnnotationNamedField>[])
          _referenceAnnotationStatus(field.type, reference, binding),
      ]);
    }

    if (type is! NamedType) {
      return DynamicStatus.unknown;
    }

    final name = type.name.lexeme;
    final prefix = type.importPrefix?.name.lexeme;

    if (prefix == null) {
      if (name == 'dynamic') {
        return DynamicStatus.dynamicType;
      }

      if (name == 'void') {
        return DynamicStatus.known;
      }

      final status = binding(name);

      if (status != DynamicStatus.unknown) {
        return status;
      }
    }

    final arguments = type.typeArguments?.arguments.map((argument) => _referenceAnnotationStatus(argument, reference, binding)).toList();

    if (arguments?.contains(DynamicStatus.dynamicType) ?? false) {
      return DynamicStatus.dynamicType;
    }

    final declarations = _referenceTypes.inLibrary(reference.library!, name, prefix: prefix);

    return declarations.isEmpty
        ? DynamicStatus.unknown
        : combineStatuses([for (final declaration in declarations) _referenceDeclarationStatus(declaration, arguments)]);
  }

  DynamicStatus withBindings(
    HeimdallDeclaration model,
    List<TypeAnnotation>? arguments,
    CompilationUnitMember origin,
    DynamicStatus Function() inspect, {
    ({List<DynamicStatus> statuses, List<bool?> roots})? inferred,
    List<DynamicStatus>? argumentStatuses,
  }) {
    final declaration = model.node;
    final parameters = model.declaredTypeParameters;
    final previous = _bindings;
    final previousRoots = _directDynamicBindings;
    final explicit =
        inferred?.statuses ??
        argumentStatuses ??
        [
          for (final argument in arguments ?? <TypeAnnotation>[]) typeStatus(argument, origin, nonNullable: false),
        ];
    final roots =
        inferred?.roots ??
        [
          for (final argument in arguments ?? <TypeAnnotation>[]) _directDynamicType(argument, origin),
        ];

    _bindings = {...previous};
    _directDynamicBindings = {...previousRoots};

    try {
      // Resolve references between bounds recursively, without guessing cycles.
      final evaluating = <TypeParameter>{};
      DynamicStatus defaultFor(TypeParameter parameter) {
        if (_bindings.containsKey(parameter)) {
          return _bindings[parameter]!;
        }

        if (!evaluating.add(parameter)) {
          return DynamicStatus.unknown;
        }

        final bound = parameter.bound;

        for (final other in parameters) {
          if (other != parameter && !_bindings.containsKey(other) && !evaluating.contains(other)) {
            _bindings[other] = defaultFor(other);
          }
        }

        final status = bound == null ? DynamicStatus.dynamicType : typeStatus(bound, declaration, nonNullable: false);
        evaluating.remove(parameter);
        return status;
      }

      for (var i = 0; i < parameters.length; i++) {
        if (arguments != null || inferred != null) {
          _bindings[parameters[i]] = i < explicit.length ? explicit[i] : DynamicStatus.unknown;
          _directDynamicBindings[parameters[i]] = i < roots.length ? roots[i] : null;
        }
      }

      for (final parameter in parameters) {
        _bindings[parameter] = _bindings[parameter] ?? defaultFor(parameter);
        _directDynamicBindings.putIfAbsent(parameter, () => _directDynamicType(parameter.bound, declaration));
      }

      return inspect();
    } finally {
      _bindings = previous;
      _directDynamicBindings = previousRoots;
    }
  }

  bool? _directDynamicType(TypeAnnotation? type, CompilationUnitMember origin) =>
      _mixinTypes.isDynamic(MixinTypeArgument(type, ReferenceTypeDeclaration(declaration: origin)), _directDynamicBindings);

  CompilationUnitMember ownerOf(AstNode node, CompilationUnitMember fallback) {
    var result = fallback;

    for (AstNode? parent = node; parent != null; parent = parent.parent) {
      if (parent is CompilationUnitMember) {
        result = parent;
      }
    }

    return result;
  }

  DynamicStatus get implicitDynamicStatus => ignoredTypeKeys.contains('dynamic') ? DynamicStatus.known : DynamicStatus.dynamicType;

  DynamicStatus withCallBindings(
    AstNode declaration,
    TypeArgumentList? types,
    FormalParameterList? parameters,
    ArgumentList arguments,
    CompilationUnitMember origin,
    DynamicStatus Function() inspect, {
    HeimdallDeclaration? declarationModel,
  }) {
    final previous = _bindings;
    final previousRoots = _directDynamicBindings;

    _bindings = {...previous};
    _directDynamicBindings = {...previousRoots};

    try {
      var model = declarationModel;

      if (model == null && declaration is CompilationUnitMember && declaration.parent is CompilationUnit) {
        model = valueLookup.modelOf(declaration);
      }

      late final matches = const GenericArgumentCollector().collect(parameters, arguments, model);
      late final owner = ownerOf(declaration, origin);
      final genericParameters = model?.declaredTypeParameters ?? declaration.declaredTypeParameters;

      for (var i = 0; i < genericParameters.length; i++) {
        final generic = genericParameters[i];

        if (types != null && i < types.arguments.length) {
          _bindings[generic] = typeStatus(types.arguments[i], origin, nonNullable: false);
          _directDynamicBindings[generic] = _directDynamicType(types.arguments[i], origin);
          continue;
        }

        final candidates = matches[generic.name.lexeme];

        if (candidates == null) {
          final bound = generic.bound;
          _bindings[generic] = bound == null ? implicitDynamicStatus : typeStatus(bound, owner, nonNullable: false);
          _directDynamicBindings[generic] = _directDynamicType(bound, owner);
          continue;
        }

        _inferBinding(generic, candidates, origin);
      }

      return inspect();
    } finally {
      _bindings = previous;
      _directDynamicBindings = previousRoots;
    }
  }

  void _inferBinding(
    TypeParameter generic,
    List<GenericArgument> candidates,
    CompilationUnitMember origin,
  ) {
    final inferred = <DynamicStatus>[];
    bool? directDynamic = false;

    for (final candidate in candidates) {
      DynamicStatus evaluate() => expressionStatus(candidate.expression, origin);

      final status = withNonNullableTypes(candidate.nullable, evaluate);
      inferred.add(status);

      if (status != DynamicStatus.dynamicType || directDynamic == true) {
        continue;
      }

      final nonNullable = candidate.nullable ? status : withNonNullableTypes(true, evaluate);

      if (nonNullable == DynamicStatus.known) {
        directDynamic = true;
      } else if (nonNullable == DynamicStatus.unknown) {
        directDynamic = null;
      }
    }

    _bindings[generic] = combineStatuses(inferred);
    _directDynamicBindings[generic] = directDynamic;
  }

  DynamicStatus constructorStatus(
    HeimdallDeclaration model,
    String? name,
    ArgumentList arguments,
    CompilationUnitMember origin, {
    TypeArgumentList? types,
    ConstructorDeclaration? constructor,
  }) {
    final declaration = model.node;

    if (ignoredTypeKeys.contains(declaration.name)) {
      return DynamicStatus.known;
    }

    if (types != null && ignoredTypeKeys.contains(signatureTypeKey('${declaration.name}${types.toSource()}'))) {
      return DynamicStatus.known;
    }

    final selected = constructor ?? model.constructors.where((candidate) => candidate.name?.lexeme == name).firstOrNull;
    final parameters = model.declaredTypeParameters;

    return withCallBindings(
      declaration,
      types,
      selected?.parameters,
      arguments,
      origin,
      () => combineStatuses(parameters.map((parameter) => _bindings[parameter] ?? DynamicStatus.unknown)),
      declarationModel: model,
    );
  }

  DynamicStatus inParent(
    NamedType type,
    CompilationUnitMember origin,
    DynamicStatus Function(HeimdallDeclaration) inspect, {
    DynamicStatus? Function(ReferenceTypeDeclaration)? referenceSignature,
  }) {
    final references = _referenceTypes.visible(origin, type.name.lexeme, prefix: type.importPrefix?.name.lexeme);

    if (references.isEmpty) {
      return DynamicStatus.unknown;
    }

    // Inspect every conditional alternative before combining statuses: callbacks
    // also record whether an inherited member was found.
    return combineStatuses([for (final reference in references) _inParentAlternative(type, origin, reference, inspect, referenceSignature)]);
  }

  DynamicStatus _inParentAlternative(
    NamedType type,
    CompilationUnitMember origin,
    ReferenceTypeDeclaration reference,
    DynamicStatus Function(HeimdallDeclaration) inspect,
    DynamicStatus? Function(ReferenceTypeDeclaration)? referenceSignature,
  ) {
    if (reference.library != null) {
      return referenceSignature?.call(reference) ?? DynamicStatus.unknown;
    }

    final model = _localModel(reference);
    final parent = model.node;

    if (parent is GenericTypeAlias && parent.type is NamedType) {
      if (!activeDeclarations.add(parent)) {
        return DynamicStatus.unknown;
      }

      try {
        return withBindings(
          model,
          type.typeArguments?.arguments,
          origin,
          () => inParent(parent.type as NamedType, parent, inspect),
          inferred: mixinArgumentStatuses(type, origin, reference),
        );
      } finally {
        activeDeclarations.remove(parent);
      }
    }

    if (parent is TypeAlias) {
      return DynamicStatus.unknown;
    }

    return withBindings(
      model,
      type.typeArguments?.arguments,
      origin,
      () => inspect(model),
      inferred: mixinArgumentStatuses(type, origin, reference),
    );
  }

  HeimdallDeclaration _localModel(ReferenceTypeDeclaration reference) {
    return reference.model ?? valueLookup.modelOf(reference.declaration);
  }

  HeimdallDeclaration? localType(CompilationUnitMember origin, String name, {String? prefix}) {
    final references = _referenceTypes.visible(origin, name, prefix: prefix);
    final reference = references.singleOrNull;

    if (reference == null || reference.library != null) {
      return null;
    }

    return _localModel(reference);
  }

  HeimdallDeclaration? localDeclaration(CompilationUnitMember origin, String name, {String? prefix}) {
    final model = localType(origin, name, prefix: prefix);

    return model?.node is TypeAlias ? null : model;
  }
}
