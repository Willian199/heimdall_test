import 'package:heimdall_test/heimdall_test.dart';

abstract final class _RegexPatterns {
  static final whitespace = RegExp(r'\s+');
}

/// Checks public API signatures through `Heimdall.code()`.
///
/// Public signatures include written types and types inferred for public
/// declarations. This check uses the imported AST and visible reference sources;
/// it does not require a successful build or a resolved analyzer session.
extension HeimdallPublicDynamicSignatureRule on HeimdallCodeSight {
  /// Reports public signatures that expose explicit or inferred `dynamic`.
  ///
  /// **Selection.** [pathPattern] selects files relative to the imported root,
  /// defaulting to all imported files. Checks public top-level functions,
  /// variables, type aliases and type declarations. For selected types, checks
  /// public fields, method/getter returns and method/constructor parameters,
  /// together with type annotations in their declaration headers. Private
  /// top-level declarations and private members are excluded. Wildcard parameters
  /// named `_` are ignored even when explicitly annotated `dynamic`.
  ///
  /// **What fails.** Includes signatures such as `dynamic load()`,
  /// `void save(value)` and `List<dynamic> get values`. A raw `List` can also
  /// expose `dynamic` through an omitted type argument; explicit `List<String>`
  /// does not fail for that reason. A type parameter or a bound can change the
  /// result, so omitted arguments are not automatically classified as `dynamic`.
  /// Unannotated top-level functions and non-overriding methods/getters expose
  /// dynamic returns even when their bodies return typed literals. Overridden
  /// signatures can inherit types from visible parent declarations.
  ///
  /// **Declaration exclusions.** [ignoredPathPatterns] excludes matching files.
  /// Uses [pathMatches]; a pattern without `.dart` is also tried with `.dart`
  /// appended. [ignoredDeclarationNames] excludes exact public top-level names,
  /// and [ignoredDeclarationNamePatterns] excludes names matched by `hasMatch`.
  /// For a declaration such as `var first = ..., second = ...`, variable names
  /// are considered separately. These name exclusions do not select individual
  /// members inside a retained class; excluding the class excludes its members.
  ///
  /// **Type exclusions.** [ignoredTypes] exempts written type signatures,
  /// including nested occurrences. `{'Map<String, dynamic>'}` exempts that
  /// signature, including its nullable form. A bare name such as `Map` exempts
  /// all its type arguments. Whitespace and outer nullability are ignored, but
  /// import prefixes and supplied arguments must match: `core.Map` differs from
  /// `Map`. These entries are signatures, not regular expressions or semantic
  /// type-equivalence queries.
  ///
  /// **Reference libraries.** Omitted generic arguments are resolved from visible
  /// declarations and their bounds, respecting prefixes, import/export
  /// combinators, reexports and lexical type parameters. Mixin arguments can be
  /// inferred from `on` constraints using the superclass and preceding mixins.
  /// SDK and package sources are consulted only when permitted by the importer's
  /// [ReferenceImportOptions]. Consultation is lazy and does not add those sources
  /// as validation subjects.
  ///
  /// [externalGenericTypeNames] is a fallback for unresolved generic types: an
  /// omitted argument list on a listed type counts as `dynamic`. `Response`
  /// matches both `Response` and `http.Response`; `http.Response` restricts the
  /// fallback to that prefix. This does not load that library or override a
  /// visible local declaration or type parameter.
  ///
  /// **Limits.** Local inference follows supported variable initializers,
  /// closures, imported values, members and common SDK collection/Future/Stream
  /// operations. Unknown types produce no finding; a passing report therefore
  /// does not prove that every public type was resolved. This is a signature
  /// check, not a ban on `dynamic` in private implementation code or a replacement
  /// for full analyzer type checking. `checkedCount` counts selected top-level
  /// declarations, not each checked member or exposed type.
  ///
  /// ```dart
  /// Heimdall.code()
  ///     .publicSignaturesShouldNotUseDynamic(
  ///       pathPattern: 'api/**',
  ///       ignoredPathPatterns: ['api/legacy/**'],
  ///       ignoredTypes: {'Map<String, dynamic>'},
  ///       externalGenericTypeNames: ['Response'],
  ///     )
  ///     .check(project)
  ///     .assertNoFindings();
  /// ```
  HeimdallRule<HeimdallDeclaration> publicSignaturesShouldNotUseDynamic({
    String pathPattern = '**',
    List<String> ignoredPathPatterns = const [],
    Set<String> ignoredDeclarationNames = const {},
    List<RegExp> ignoredDeclarationNamePatterns = const [],
    Set<String> ignoredTypes = const {},
    List<String> externalGenericTypeNames = const [],
  }) {
    final ignoredTypeKeys = {for (final type in ignoredTypes) _typeKey(type)};
    final externalTypeNames = externalGenericTypeNames.toSet();
    return HeimdallRule(
      descriptionPrefix: 'public signatures',
      selector: (project) => project.declarations.where(
        (declaration) =>
            (declaration.node is TopLevelVariableDeclaration
                ? (declaration.node as TopLevelVariableDeclaration).variables.variables.any((variable) => !variable.name.lexeme.startsWith('_'))
                : declaration.isPublic) &&
            pathMatches(declaration.relativePath, pathPattern) &&
            !_isIgnoredPublicSignatureDeclaration(
              declaration,
              ignoredPathPatterns: ignoredPathPatterns,
              ignoredDeclarationNames: ignoredDeclarationNames,
              ignoredDeclarationNamePatterns: ignoredDeclarationNamePatterns,
            ),
      ),
      predicate: const HeimdallPredicate(
        'public declarations',
        _allDeclarations,
      ),
      condition: HeimdallCondition('not use dynamic', (
        item,
        project,
      ) {
        // Inference bindings and recursion guards live only for this declaration.
        // Syntax and visibility indexes are already shared by the project.
        final resolver = _RawGenericTypeResolver(project, ignoredTypeKeys, externalTypeNames);
        final findings = _publicDynamicSignatureFindings(
          item,
          project,
          resolver,
          ignoredVariableNames: ignoredDeclarationNames,
          ignoredVariableNamePatterns: ignoredDeclarationNamePatterns,
        );
        return HeimdallFindings(
          subject: item,
          passed: findings.isEmpty,
          findings: findings,
        );
      }),
    );
  }
}

bool _allDeclarations(HeimdallDeclaration _, HeimdallProject project) => true;

bool _isIgnoredPublicSignatureDeclaration(
  HeimdallDeclaration subject, {
  required List<String> ignoredPathPatterns,
  required Set<String> ignoredDeclarationNames,
  required List<RegExp> ignoredDeclarationNamePatterns,
}) {
  final declaration = subject.node;
  return ignoredPathPatterns.any(
        (pattern) => _pathMatchesSignatureIgnore(
          subject.relativePath,
          pattern,
        ),
      ) ||
      (declaration is TopLevelVariableDeclaration
          ? declaration.variables.variables
                .where((variable) => !variable.name.lexeme.startsWith('_'))
                .every(
                  (variable) =>
                      ignoredDeclarationNames.contains(variable.name.lexeme) ||
                      ignoredDeclarationNamePatterns.any((pattern) => pattern.hasMatch(variable.name.lexeme)),
                )
          : ignoredDeclarationNames.contains(declaration.name) ||
                ignoredDeclarationNamePatterns.any((pattern) => pattern.hasMatch(declaration.name)));
}

bool _pathMatchesSignatureIgnore(String relativePath, String pattern) {
  final normalizedPattern = normalizePath(pattern);
  if (pathMatches(relativePath, normalizedPattern)) {
    return true;
  }
  if (normalizedPattern.endsWith('.dart')) {
    return false;
  }
  return pathMatches(relativePath, '$normalizedPattern.dart');
}

List<HeimdallValidationInfo> _publicDynamicSignatureFindings(
  HeimdallDeclaration subject,
  HeimdallProject project,
  _RawGenericTypeResolver rawGenericTypes, {
  Set<String> ignoredVariableNames = const {},
  List<RegExp> ignoredVariableNamePatterns = const [],
}) {
  final declaration = subject.node;
  final findings = <HeimdallValidationInfo>[];
  _addSignatureHeaderFindings(findings, subject, project, rawGenericTypes);
  if (declaration is FunctionDeclaration) {
    _addReturnTypeFinding(
      findings,
      filePath: subject.sourcePath,
      line: subject.line,
      type: declaration.returnType,
      inferredStatus: declaration.returnType == null ? rawGenericTypes.functionReturnStatus(declaration, declaration) : null,
      name: declaration.name.lexeme,
      project: project,
      origin: declaration,
      rawGenericTypes: rawGenericTypes,
    );
    _addParameterFindings(
      findings,
      project: project,
      origin: declaration,
      rawGenericTypes: rawGenericTypes,
      filePath: subject.sourcePath,
      lineFor: (node) => subject.sourceLocationAt(node.offset).line,
      ownerName: declaration.name.lexeme,
      parameters: declaration.functionExpression.parameters?.parameters ?? const [],
    );
  } else if (declaration is TopLevelVariableDeclaration) {
    for (final variable in declaration.variables.variables) {
      if (variable.name.lexeme.startsWith('_') ||
          ignoredVariableNames.contains(variable.name.lexeme) ||
          ignoredVariableNamePatterns.any((pattern) => pattern.hasMatch(variable.name.lexeme))) {
        continue;
      }
      _addVariableTypeFinding(
        findings,
        filePath: subject.sourcePath,
        line: subject.sourceLocationAt(variable.offset).line,
        type: declaration.variables.type,
        variable: variable,
        name: variable.name.lexeme,
        project: project,
        origin: declaration,
        rawGenericTypes: rawGenericTypes,
      );
    }
  } else if (declaration is TypeAlias) {
    _addTypeAliasFindings(
      findings,
      subject,
      project,
      rawGenericTypes: rawGenericTypes,
    );
  }

  for (final field in declaration.fields) {
    for (final variable in field.fields.variables) {
      if (variable.name.lexeme.startsWith('_')) {
        continue;
      }
      _addVariableTypeFinding(
        findings,
        filePath: subject.sourcePath,
        line: subject.sourceLocationAt(variable.offset).line,
        type: field.fields.type,
        variable: variable,
        name: variable.name.lexeme,
        project: project,
        origin: declaration,
        rawGenericTypes: rawGenericTypes,
      );
    }
  }

  for (final method in declaration.methods) {
    if (!method.isPublic) {
      continue;
    }
    final ClassMember methodMember = method;
    _addReturnTypeFinding(
      findings,
      filePath: subject.sourcePath,
      line: method.line,
      type: method.returnType,
      inferredStatus: method.returnType == null ? rawGenericTypes.methodReturnStatus(method, declaration) : null,
      name: method.name.lexeme,
      project: project,
      origin: declaration,
      rawGenericTypes: rawGenericTypes,
    );
    _addParameterFindings(
      findings,
      project: project,
      origin: declaration,
      rawGenericTypes: rawGenericTypes,
      filePath: subject.sourcePath,
      lineFor: (node) => subject.sourceLocationAt(node.offset).line,
      ownerName: method.name.lexeme,
      member: methodMember,
      parameters: methodMember.parameters,
    );
  }

  for (final constructor in declaration.constructors) {
    if (!constructor.isPublic) {
      continue;
    }
    final ClassMember constructorMember = constructor;
    _addParameterFindings(
      findings,
      project: project,
      origin: declaration,
      rawGenericTypes: rawGenericTypes,
      filePath: subject.sourcePath,
      lineFor: (node) => subject.sourceLocationAt(node.offset).line,
      ownerName: _constructorDisplayName(declaration, constructor.name?.lexeme),
      member: constructorMember,
      parameters: constructorMember.parameters,
    );
  }

  return findings;
}

void _addTypeAliasFindings(
  List<HeimdallValidationInfo> findings,
  HeimdallDeclaration subject,
  HeimdallProject project, {
  required _RawGenericTypeResolver rawGenericTypes,
}) {
  final declaration = subject.node as TypeAlias;
  switch (declaration) {
    case GenericTypeAlias(:final type):
      if (rawGenericTypes.isIgnoredType(type)) {
        return;
      }
      if (type is GenericFunctionType) {
        _addFunctionTypeAliasFindings(
          findings,
          subject,
          project,
          rawGenericTypes: rawGenericTypes,
          returnType: type.returnType,
          parameters: type.parameters.parameters,
        );
      } else {
        _addVariableTypeFinding(
          findings,
          filePath: subject.sourcePath,
          line: subject.line,
          type: type,
          name: declaration.name.lexeme,
          project: project,
          origin: declaration,
          rawGenericTypes: rawGenericTypes,
        );
      }
    case FunctionTypeAlias(:final returnType, :final parameters):
      _addFunctionTypeAliasFindings(
        findings,
        subject,
        project,
        rawGenericTypes: rawGenericTypes,
        returnType: returnType,
        parameters: parameters.parameters,
      );
  }
}

void _addFunctionTypeAliasFindings(
  List<HeimdallValidationInfo> findings,
  HeimdallDeclaration subject,
  HeimdallProject project, {
  required _RawGenericTypeResolver rawGenericTypes,
  required TypeAnnotation? returnType,
  required Iterable<FormalParameter> parameters,
}) {
  final declaration = subject.node as TypeAlias;
  _addReturnTypeFinding(
    findings,
    filePath: subject.sourcePath,
    line: subject.line,
    type: returnType,
    inferredStatus: returnType == null ? DynamicStatus.dynamicType : null,
    name: declaration.name.lexeme,
    project: project,
    origin: declaration,
    rawGenericTypes: rawGenericTypes,
  );
  _addParameterFindings(
    findings,
    project: project,
    origin: declaration,
    rawGenericTypes: rawGenericTypes,
    filePath: subject.sourcePath,
    lineFor: (node) => subject.sourceLocationAt(node.offset).line,
    ownerName: declaration.name.lexeme,
    parameters: parameters,
  );
}

void _addReturnTypeFinding(
  List<HeimdallValidationInfo> findings, {
  required String filePath,
  required int line,
  required TypeAnnotation? type,
  required String name,
  required HeimdallProject project,
  required CompilationUnitMember origin,
  required _RawGenericTypeResolver rawGenericTypes,
  DynamicStatus? inferredStatus,
}) {
  if (inferredStatus != DynamicStatus.dynamicType &&
      !_typeContainsPublicDynamic(
        type,
        project: project,
        origin: origin,
        rawGenericTypes: rawGenericTypes,
      )) {
    return;
  }
  findings.add(
    HeimdallValidationInfo(
      filePath: filePath,
      line: line,
      message: '$name has public dynamic return type',
    ),
  );
}

void _addParameterFindings(
  List<HeimdallValidationInfo> findings, {
  required HeimdallProject project,
  required CompilationUnitMember origin,
  required _RawGenericTypeResolver rawGenericTypes,
  required String filePath,
  required int Function(AstNode node) lineFor,
  required String ownerName,
  required Iterable<FormalParameter> parameters,
  ClassMember? member,
}) {
  for (final parameter in parameters) {
    if (!_isDynamicParameter(
      parameter,
      project: project,
      origin: origin,
      rawGenericTypes: rawGenericTypes,
      member: member,
    )) {
      continue;
    }
    findings.add(
      HeimdallValidationInfo(
        filePath: filePath,
        line: lineFor(parameter),
        message: '$ownerName has public dynamic parameter ${parameter.name?.lexeme ?? '<unnamed>'}',
      ),
    );
  }
}

void _addVariableTypeFinding(
  List<HeimdallValidationInfo> findings, {
  required String filePath,
  required int line,
  required TypeAnnotation? type,
  required String name,
  required HeimdallProject project,
  required CompilationUnitMember origin,
  required _RawGenericTypeResolver rawGenericTypes,
  VariableDeclaration? variable,
}) {
  if (!(type == null && variable != null
      ? rawGenericTypes.variableStatus(variable, origin) == DynamicStatus.dynamicType
      : _typeContainsPublicDynamic(
          type,
          project: project,
          origin: origin,
          rawGenericTypes: rawGenericTypes,
        ))) {
    return;
  }
  findings.add(
    HeimdallValidationInfo(
      filePath: filePath,
      line: line,
      message: '$name has public dynamic type',
    ),
  );
}

bool _isDynamicParameter(
  FormalParameter parameter, {
  required HeimdallProject project,
  required CompilationUnitMember origin,
  required _RawGenericTypeResolver rawGenericTypes,
  ClassMember? member,
}) => rawGenericTypes.parameterStatus(parameter, origin, member: member) == DynamicStatus.dynamicType;
bool _isWildcardParameter(FormalParameter parameter) => parameter.name?.lexeme == '_';

String _constructorDisplayName(CompilationUnitMember declaration, String? name) {
  return name == null || name == 'new' ? declaration.name : '${declaration.name}.$name';
}

bool _typeContainsPublicDynamic(
  TypeAnnotation? type, {
  required HeimdallProject project,
  required CompilationUnitMember origin,
  required _RawGenericTypeResolver rawGenericTypes,
}) => rawGenericTypes.typeStatus(type, origin) == DynamicStatus.dynamicType;

final class _SdkValue {
  const _SdkValue({required this.name, required this.arguments, this.element});

  final String name;
  final List<DynamicStatus> arguments;
  final _SdkValue? element;
}

// SDK types whose omitted, unbounded arguments default to dynamic.
// Bounded types such as WeakReference<T extends Object> are deliberately excluded.

String _typeKey(String type) {
  final key = type.replaceAll(_RegexPatterns.whitespace, '');
  return key.endsWith('?') ? key.substring(0, key.length - 1) : key;
}

DynamicStatus _combine(Iterable<DynamicStatus> values) {
  var result = DynamicStatus.known;
  for (final value in values) {
    if (value == DynamicStatus.dynamicType) {
      return value;
    }
    if (value == DynamicStatus.unknown) {
      result = value;
    }
  }
  return result;
}

/// Declaration-local inference using the project's shared syntax and visibility.
final class _RawGenericTypeResolver {
  _RawGenericTypeResolver(this._project, this._ignoredTypeKeys, this._externalGenericTypeNames);

  final HeimdallProject _project;
  final Set<String> _ignoredTypeKeys;
  final Set<String> _externalGenericTypeNames;
  late final ReferenceTypeLookup _referenceTypes = _project.referenceTypes;
  late final TypeSyntaxCache _syntax = _project.typeSyntax;
  late final _mixinTypes = MixinTypeInference(_referenceTypes, _syntax);
  late final _referenceSignatures = ReferenceSignatureQueries(_referenceTypes, _syntax, _referenceAnnotationStatus);

  final _referenceActive = <ReferenceTypeDeclaration>{};
  final _typeKeys = Map<TypeAnnotation, String>.identity();

  bool isIgnoredType(TypeAnnotation type) {
    if (_ignoredTypeKeys.isEmpty) {
      return false;
    }
    final key = _typeKeys[type] ??= _typeKey(type.toSource());
    if (_ignoredTypeKeys.contains(key)) {
      return true;
    }
    if (type is! NamedType) {
      return false;
    }
    final prefix = type.importPrefix?.name.lexeme;
    final name = prefix == null ? type.name.lexeme : '$prefix.${type.name.lexeme}';
    return _ignoredTypeKeys.contains(name);
  }

  bool _isIgnoredLiteralType(String name, TypeArgumentList? arguments) {
    if (_ignoredTypeKeys.contains(name)) {
      return true;
    }
    // Empty literals without a contextual type infer dynamic arguments.
    final signature = arguments?.toSource() ?? (name == 'Map' ? '<dynamic, dynamic>' : '<dynamic>');
    return _ignoredTypeKeys.contains(_typeKey('$name$signature'));
  }

  final Set<AstNode> _active = {};
  final Set<AstNode> _expressionActive = {};
  final Set<AstNode> _typeActive = {};
  final Set<({CompilationUnitMember declaration, String name, bool call, MethodInvocation? invocation})> _memberActive = {};
  Map<TypeParameter, DynamicStatus> _bindings = {};
  Map<TypeParameter, bool?> _directDynamicBindings = {};
  bool _nonNullableTypes = false;
  final Map<FormalParameter, DynamicStatus> _callbackBindings = {};
  final Map<FormalParameter, _SdkValue> _callbackValues = {};
  final Set<Expression> _sdkActive = {};

  T _withNonNullableTypes<T>(bool nonNullable, T Function() inspect) {
    final previous = _nonNullableTypes;
    _nonNullableTypes = nonNullable;
    try {
      return inspect();
    } finally {
      _nonNullableTypes = previous;
    }
  }

  DynamicStatus typeStatus(TypeAnnotation? type, CompilationUnitMember origin, {bool? nonNullable}) {
    if (nonNullable != null) {
      return _withNonNullableTypes(nonNullable, () => typeStatus(type, origin));
    }
    if (type == null) {
      return DynamicStatus.unknown;
    }
    if (isIgnoredType(type)) {
      return DynamicStatus.known;
    }
    if (type is RecordTypeAnnotation) {
      return _combine([
        for (final field in type.positionalFields) typeStatus(field.type, origin, nonNullable: false),
        for (final field in type.namedFields?.fields ?? <RecordTypeAnnotationNamedField>[]) typeStatus(field.type, origin, nonNullable: false),
      ]);
    }
    if (type is GenericFunctionType) {
      return _withNonNullableTypes(
        false,
        () => _combine([
          if (type.returnType == null) DynamicStatus.dynamicType else typeStatus(type.returnType, origin),
          for (final parameter in type.parameters.parameters) parameterStatus(parameter, origin),
          for (final parameter in type.typeParameters?.typeParameters ?? <TypeParameter>[])
            if (parameter.bound != null) typeStatus(parameter.bound, origin),
        ]),
      );
    }
    if (type is! NamedType) {
      return DynamicStatus.unknown;
    }
    if (type.importPrefix == null && type.name.lexeme == 'dynamic') {
      return _nonNullableTypes ? DynamicStatus.known : DynamicStatus.dynamicType;
    }
    final arguments = type.typeArguments?.arguments;
    final argumentStatus = _combine([for (final argument in arguments ?? <TypeAnnotation>[]) typeStatus(argument, origin, nonNullable: false)]);
    if (argumentStatus == DynamicStatus.dynamicType) {
      return argumentStatus;
    }
    final parameter = _syntax.parameterOf(type);
    if (parameter != null) {
      final status = _bindings[parameter] ?? DynamicStatus.known;
      if (_nonNullableTypes && status == DynamicStatus.dynamicType) {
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
    return _combine(
      declarations.map((reference) {
        final inferred = _mixinArgumentStatuses(type, origin, reference);
        return reference.library != null
            ? _referenceDeclarationStatus(
                reference,
                inferred?.statuses ?? arguments?.map((argument) => typeStatus(argument, origin, nonNullable: false)).toList(),
              )
            : _localDeclarationStatus(reference.declaration, arguments, origin, inferred: inferred);
      }),
    );
  }

  ({List<DynamicStatus> statuses, List<bool?> roots})? _mixinArgumentStatuses(
    NamedType type,
    CompilationUnitMember origin,
    ReferenceTypeDeclaration reference,
  ) {
    if (type.typeArguments != null || type.parent is! WithClause) {
      return null;
    }
    final arguments = _mixinTypes.argumentsFor(type, (declaration: origin, library: null), reference);
    final active = <MixinTypeArgument>{};
    final statuses = <MixinTypeArgument, DynamicStatus>{};
    DynamicStatus statusOf(MixinTypeArgument? argument) {
      if (statuses[argument] case final status?) {
        return status;
      }
      if (argument == null || !active.add(argument)) {
        return DynamicStatus.unknown;
      }
      try {
        if (argument.type == null) {
          return DynamicStatus.dynamicType;
        }
        final bindings = {for (final entry in argument.bindings.entries) entry.key: statusOf(entry.value)};
        final roots = {for (final entry in argument.bindings.entries) entry.key: _mixinTypes.isDynamic(entry.value, _directDynamicBindings)};
        final previous = _bindings;
        final previousRoots = _directDynamicBindings;
        _bindings = {...previous, ...bindings};
        _directDynamicBindings = {...previousRoots, ...roots};
        try {
          return statuses[argument] = argument.origin.library == null
              ? typeStatus(argument.type, argument.origin.declaration, nonNullable: false)
              : _withNonNullableTypes(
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
    CompilationUnitMember declaration,
    List<TypeAnnotation>? arguments,
    CompilationUnitMember origin, {
    ({List<DynamicStatus> statuses, List<bool?> roots})? inferred,
  }) {
    if (!_active.add(declaration)) {
      return DynamicStatus.unknown;
    }
    try {
      return _withBindings(declaration, arguments, origin, () {
        if (declaration is GenericTypeAlias) {
          return typeStatus(declaration.type, declaration);
        }
        if (declaration is FunctionTypeAlias) {
          return _combine([
            if (declaration.returnType == null) DynamicStatus.dynamicType else typeStatus(declaration.returnType, declaration),
            for (final parameter in declaration.parameters.parameters) parameterStatus(parameter, declaration),
          ]);
        }
        return _combine(declaration.declaredTypeParameters.map((parameter) => _bindings[parameter] ?? DynamicStatus.unknown));
      }, inferred: inferred);
    } finally {
      _active.remove(declaration);
    }
  }

  bool _isSdkType(CompilationUnitMember origin, String name, String? prefix) {
    final declarations = _referenceTypes.visible(origin, name, prefix: prefix);
    return declarations.isNotEmpty && declarations.every((reference) => reference.library?.uri.startsWith('dart:') ?? false);
  }

  DynamicStatus _referenceDeclarationStatus(ReferenceTypeDeclaration reference, List<DynamicStatus>? arguments) {
    if (!_referenceActive.add(reference)) {
      return DynamicStatus.unknown;
    }
    try {
      final defaultFor = _referenceSignatures.bindingsFor(reference, arguments);
      final declaration = reference.declaration;
      if (declaration is GenericTypeAlias) {
        return _referenceAnnotationStatus(declaration.type, reference, defaultFor);
      }
      if (declaration is FunctionTypeAlias) {
        return _combine([
          _referenceAnnotationStatus(declaration.returnType, reference, defaultFor),
          for (final parameter in declaration.parameters.parameters) _referenceAnnotationStatus(parameter.type, reference, defaultFor),
        ]);
      }
      return _combine([for (final parameter in declaration.declaredTypeParameters) defaultFor(parameter.name.lexeme)]);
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
      return _combine([
        _referenceAnnotationStatus(type.returnType, reference, nested),
        for (final parameter in type.parameters.parameters) _referenceAnnotationStatus(parameter.type, reference, nested),
        for (final parameter in type.typeParameters?.typeParameters ?? <TypeParameter>[])
          if (parameter.bound != null) _referenceAnnotationStatus(parameter.bound, reference, nested),
      ]);
    }
    if (type is RecordTypeAnnotation) {
      return _combine([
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
      if (name == 'void' || name == 'Never') {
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
        : _combine([for (final declaration in declarations) _referenceDeclarationStatus(declaration, arguments)]);
  }

  DynamicStatus _withBindings(
    CompilationUnitMember declaration,
    List<TypeAnnotation>? arguments,
    CompilationUnitMember origin,
    DynamicStatus Function() inspect, {
    ({List<DynamicStatus> statuses, List<bool?> roots})? inferred,
  }) {
    final parameters = declaration.declaredTypeParameters;
    final previous = _bindings;
    final previousRoots = _directDynamicBindings;
    final explicit = inferred?.statuses ?? [for (final argument in arguments ?? <TypeAnnotation>[]) typeStatus(argument, origin, nonNullable: false)];
    final roots = inferred?.roots ?? [for (final argument in arguments ?? <TypeAnnotation>[]) _directDynamicType(argument, origin)];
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
      _mixinTypes.isDynamic(MixinTypeArgument(type, (declaration: origin, library: null)), _directDynamicBindings);

  DynamicStatus variableStatus(VariableDeclaration variable, CompilationUnitMember origin) {
    if (!_active.add(variable)) {
      return DynamicStatus.unknown;
    }
    try {
      final list = variable.parent;
      if (list is VariableDeclarationList && list.type != null) {
        return typeStatus(list.type, origin);
      }
      return variable.initializer == null ? DynamicStatus.dynamicType : expressionStatus(variable.initializer!, origin);
    } finally {
      _active.remove(variable);
    }
  }

  DynamicStatus expressionStatus(Expression expression, CompilationUnitMember origin) {
    if (!_expressionActive.add(expression)) {
      return DynamicStatus.unknown;
    }
    try {
      return _expressionStatus(expression, origin);
    } finally {
      _expressionActive.remove(expression);
    }
  }

  DynamicStatus _expressionStatus(Expression expression, CompilationUnitMember origin) {
    // Nullability removal affects the outer type, never function components,
    // collection elements or record fields.
    if (_nonNullableTypes && (expression is TypedLiteral || expression is RecordLiteral || expression is FunctionExpression)) {
      return _withNonNullableTypes(false, () => _expressionStatus(expression, origin));
    }
    if (expression is ParenthesizedExpression) {
      return expressionStatus(expression.expression, origin);
    }
    if (expression is AwaitExpression) {
      return expressionStatus(expression.expression, origin);
    }
    if (expression is PostfixExpression && expression.operator.lexeme == '!') {
      return expressionStatus(expression.operand, origin);
    }
    if (expression is PostfixExpression) {
      return expressionStatus(expression.operand, origin);
    }
    if (expression is PrefixExpression) {
      if (expression.operator.lexeme == '!') {
        return DynamicStatus.known;
      }
      return _operatorStatus(expression.operand, expression.operator.lexeme, origin);
    }
    if (expression is BinaryExpression) {
      if (const {'==', '!=', '&&', '||'}.contains(expression.operator.lexeme)) {
        return DynamicStatus.known;
      }
      if (expression.operator.lexeme == '??') {
        return _combine([expressionStatus(expression.leftOperand, origin), expressionStatus(expression.rightOperand, origin)]);
      }
      return _operatorStatus(expression.leftOperand, expression.operator.lexeme, origin);
    }
    if (expression is AssignmentExpression) {
      return expression.operator.lexeme == '='
          ? expressionStatus(expression.rightHandSide, origin)
          : _operatorStatus(expression.leftHandSide, expression.operator.lexeme.replaceAll('=', ''), origin);
    }
    if (expression is CascadeExpression) {
      return expressionStatus(expression.target, origin);
    }
    if (expression is AsExpression) {
      return typeStatus(expression.type, origin);
    }
    if (expression is MethodInvocation) {
      return _invocationStatus(expression, origin);
    }
    if (expression is FunctionExpressionInvocation) {
      return _callValue(expression.function, origin);
    }
    if (expression is PropertyAccess) {
      final target = expression.realTarget;
      return _memberStatus(target, expression.propertyName.name, origin);
    }
    if (expression is PrefixedIdentifier) {
      return _memberStatus(expression.prefix, expression.identifier.name, origin);
    }
    if (expression is IndexExpression) {
      return _indexStatus(expression.realTarget, origin);
    }
    if (expression is ListLiteral) {
      final arguments = expression.typeArguments;
      if ((arguments != null || expression.elements.isEmpty) && _isIgnoredLiteralType('List', arguments)) {
        return DynamicStatus.known;
      }
      return arguments != null
          ? _combine(arguments.arguments.map((type) => typeStatus(type, origin)))
          : expression.elements.isEmpty
          ? DynamicStatus.dynamicType
          : _collectionStatus('List', expression.elements, origin);
    }
    if (expression is SetOrMapLiteral) {
      final arguments = expression.typeArguments;
      final name = arguments == null || arguments.arguments.length == 2 ? 'Map' : 'Set';
      if ((arguments != null || expression.elements.isEmpty) && _isIgnoredLiteralType(name, arguments)) {
        return DynamicStatus.known;
      }
      return arguments != null
          ? _combine(arguments.arguments.map((type) => typeStatus(type, origin)))
          : expression.elements.isEmpty
          ? DynamicStatus.dynamicType
          : _collectionStatus(expression.elements.any((element) => element is MapLiteralEntry) ? 'Map' : 'Set', expression.elements, origin);
    }
    if (expression is RecordLiteral) {
      return _combine(expression.fields.map((field) => expressionStatus(field.fieldExpression, origin)));
    }
    if (expression is InstanceCreationExpression) {
      final sdk = _sdkConstructorStatus(
        expression.constructorName.type.name.lexeme,
        expression.constructorName.name?.name,
        expression.constructorName.type.typeArguments,
        expression.argumentList,
        origin,
        prefix: expression.constructorName.type.importPrefix?.name.lexeme,
      );
      if (sdk != null) {
        return sdk;
      }
      if (expression.constructorName.type.typeArguments == null) {
        final type = expression.constructorName.type;
        final declaration = _localDeclaration(origin, type.name.lexeme, prefix: type.importPrefix?.name.lexeme);
        if (declaration != null) {
          return _constructorStatus(declaration, expression.constructorName.name?.name, expression.argumentList, origin);
        }
      }
      // Constructor inference can supply omitted arguments. Do not treat the
      // constructor name alone as proof of implicit dynamic.
      return expression.constructorName.type.typeArguments == null ? DynamicStatus.unknown : typeStatus(expression.constructorName.type, origin);
    }
    if (expression is FunctionExpression) {
      return _combine([
        for (final parameter in expression.parameters?.parameters ?? <FormalParameter>[]) parameterStatus(parameter, origin),
        bodyStatus(expression.body, origin),
      ]);
    }
    if (expression is ConditionalExpression) {
      return _combine([expressionStatus(expression.thenExpression, origin), expressionStatus(expression.elseExpression, origin)]);
    }
    if (expression is SwitchExpression) {
      return _combine(expression.cases.map((branch) => expressionStatus(branch.expression, origin)));
    }
    if (expression is SimpleIdentifier) {
      final value = _lookupValue(expression.name, expression, origin);
      if (value != null) {
        return _valueStatus(value, origin);
      }
      return DynamicStatus.unknown;
    }
    if (expression is Literal) {
      return DynamicStatus.known;
    }
    return DynamicStatus.unknown;
  }

  AstNode? _lookupValue(String name, AstNode use, CompilationUnitMember origin) {
    for (var scope = use.parent; scope != null; scope = scope.parent) {
      if (scope is CatchClause) {
        if (scope.exceptionParameter?.name.lexeme == name) {
          return scope.exceptionType ?? scope.exceptionParameter;
        }
        if (scope.stackTraceParameter?.name.lexeme == name) {
          return scope.stackTraceParameter;
        }
      }
      if (scope is Block) {
        for (final statement in scope.statements.reversed) {
          if (statement is FunctionDeclarationStatement && statement.functionDeclaration.name.lexeme == name) {
            return statement.functionDeclaration;
          }
          if (statement.offset >= use.offset) {
            continue;
          }
          if (statement is VariableDeclarationStatement) {
            for (final variable in statement.variables.variables) {
              if (variable.name.lexeme == name) {
                return variable;
              }
            }
          }
          if (statement is PatternVariableDeclarationStatement && statement.declaration.pattern.declaresPatternName(name)) {
            return _patternVariable(statement.declaration.pattern, name);
          }
        }
      }
      if (scope is IfStatement &&
          scope.caseClause != null &&
          scope.thenStatement.containsNode(use) &&
          (scope.caseClause!).declaresPatternName(name)) {
        return scope.expression;
      }
      if (scope is IfElement && scope.caseClause != null && scope.thenElement.containsNode(use) && (scope.caseClause!).declaresPatternName(name)) {
        return scope.expression;
      }
      if (scope is SwitchPatternCase && scope.guardedPattern.pattern.declaresPatternName(name)) {
        for (var parent = scope.parent; parent != null; parent = parent.parent) {
          if (parent is SwitchStatement) {
            return parent.expression;
          }
        }
      }
      if (scope is SwitchExpressionCase && scope.guardedPattern.pattern.declaresPatternName(name)) {
        for (var parent = scope.parent; parent != null; parent = parent.parent) {
          if (parent is SwitchExpression) {
            return parent.expression;
          }
        }
      }
      if (scope is ForStatement || scope is ForElement) {
        final parts = scope is ForStatement ? scope.forLoopParts : (scope as ForElement).forLoopParts;
        if (parts is ForEachParts && !parts.iterable.containsNode(use)) {
          if (parts is ForEachPartsWithDeclaration && parts.loopVariable.name.lexeme == name && parts.loopVariable.type != null) {
            return parts.loopVariable.type;
          }
          if (parts is ForEachPartsWithDeclaration && parts.loopVariable.name.lexeme == name ||
              parts is ForEachPartsWithPattern && parts.pattern.declaresPatternName(name)) {
            return parts.iterable;
          }
        }
        if (parts is ForPartsWithDeclarations) {
          for (final variable in parts.variables.variables) {
            if (variable.name.lexeme == name) {
              return variable;
            }
          }
        }
        if (parts is ForPartsWithPattern && parts.variables.pattern.declaresPatternName(name)) {
          return parts.variables.expression;
        }
      }
      final parameters = switch (scope) {
        FunctionExpression(:final parameters) => parameters,
        MethodDeclaration(:final parameters) => parameters,
        ConstructorDeclaration(:final parameters) => parameters,
        _ => null,
      };
      for (final parameter in parameters?.parameters ?? <FormalParameter>[]) {
        if (parameter.name?.lexeme == name) {
          return parameter;
        }
      }
    }
    for (final variable in origin.fieldVariables) {
      if (variable.name.lexeme == name) {
        return variable;
      }
    }
    for (final method in origin.methods) {
      if (method.name.lexeme == name) {
        return method;
      }
    }
    for (final declaration in _project.libraryScopes.scopeOf(_project.declarationOf(origin).file).files.expand((file) => file.declarations)) {
      if (declaration is FunctionDeclaration && declaration.name.lexeme == name) {
        return declaration;
      }
      if (declaration is TopLevelVariableDeclaration) {
        for (final variable in declaration.variables.variables) {
          if (variable.name.lexeme == name) {
            return variable;
          }
        }
      }
    }
    return _importedValue(name, origin);
  }

  final Map<({String path, String name, String? prefix}), AstNode?> _importedValues = {};

  AstNode? _importedValue(String name, CompilationUnitMember origin, {String? prefix}) {
    if (name.startsWith('_')) {
      return null;
    }
    final key = (path: _project.declarationOf(origin).file.absolutePath, name: name, prefix: prefix);
    if (_importedValues.containsKey(key)) {
      return _importedValues[key];
    }
    bool exposes(Iterable<Combinator> combinators) => combinators.every(
      (combinator) => switch (combinator) {
        ShowCombinator() => combinator.shownNames.any((identifier) => identifier.name == name),
        HideCombinator() => !combinator.hiddenNames.any((identifier) => identifier.name == name),
      },
    );
    final candidates = <AstNode>{};
    void collect(HeimdallSourceFile file, Set<String> visiting) {
      if (!visiting.add(file.absolutePath)) {
        return;
      }
      for (final declaration in file.declarations) {
        if (declaration is FunctionDeclaration && declaration.name.lexeme == name) {
          candidates.add(declaration);
        }
        if (declaration is TopLevelVariableDeclaration) {
          candidates.addAll(declaration.variables.variables.where((variable) => variable.name.lexeme == name));
        }
      }
      for (final part in file.partDirectives) {
        for (final target in _project.dependencyOf(part).targetFiles) {
          collect(target, visiting);
        }
      }
      for (final export in file.exportDirectives.where((export) => exposes(export.combinators))) {
        for (final target in _project.dependencyOf(export).targetFiles) {
          collect(target, visiting);
        }
      }
    }

    for (final import in _project.libraryScopes.scopeOf(_project.declarationOf(origin).file).dependencies.whereType<ImportDirective>()) {
      if (import.prefix?.name == prefix && exposes(import.combinators)) {
        for (final target in _project.dependencyOf(import).targetFiles) {
          collect(target, <String>{});
        }
      }
    }
    // Ambiguous imports cannot establish the type of a reference.
    return _importedValues[key] = candidates.length == 1 ? candidates.single : null;
  }

  CompilationUnitMember _owner(AstNode node, CompilationUnitMember fallback) {
    var result = fallback;
    for (AstNode? parent = node; parent != null; parent = parent.parent) {
      if (parent is CompilationUnitMember) {
        result = parent;
      }
    }
    return result;
  }

  DynamicStatus _valueStatus(AstNode value, CompilationUnitMember origin) {
    final owner = _owner(value, origin);
    if (value is TypeAnnotation) {
      return typeStatus(value, owner);
    }
    if (value is CatchClauseParameter) {
      final clause = value.parent;
      return clause is CatchClause && identical(clause.exceptionParameter, value) ? _implicitDynamicStatus : DynamicStatus.known;
    }
    if (value is DeclaredVariablePattern) {
      return _patternVariableStatus(value, owner);
    }
    if (value is Expression) {
      return expressionStatus(value, owner);
    }
    if (value is VariableDeclaration) {
      return variableStatus(value, owner);
    }
    if (value is FormalParameter) {
      ClassMember? member;
      for (var node = value.parent; node != null; node = node.parent) {
        if (node is ClassMember) {
          member = node;
          break;
        }
      }
      return parameterStatus(value, owner, member: member);
    }
    if (value is MethodDeclaration) {
      return _combine([
        methodReturnStatus(value, owner),
        if (!value.isGetter)
          for (final parameter in value.parameters?.parameters ?? <FormalParameter>[]) parameterStatus(parameter, owner),
      ]);
    }
    if (value is FunctionDeclaration) {
      return _combine([
        functionReturnStatus(value, owner),
        for (final parameter in value.functionExpression.parameters?.parameters ?? <FormalParameter>[]) parameterStatus(parameter, owner),
      ]);
    }
    return DynamicStatus.unknown;
  }

  DynamicStatus functionReturnStatus(FunctionDeclaration function, CompilationUnitMember origin) {
    if (function.returnType != null) {
      return typeStatus(function.returnType, origin);
    }
    if (function.isSetter) {
      return DynamicStatus.known;
    }
    return function.parent is CompilationUnit ? _implicitDynamicStatus : bodyStatus(function.functionExpression.body, origin);
  }

  DynamicStatus get _implicitDynamicStatus => _ignoredTypeKeys.contains('dynamic') ? DynamicStatus.known : DynamicStatus.dynamicType;

  DynamicStatus _callValue(Expression expression, CompilationUnitMember origin) {
    if (expression is ParenthesizedExpression) {
      return _callValue(expression.expression, origin);
    }
    if (expression is FunctionExpression) {
      return bodyStatus(expression.body, origin);
    }
    final type = _expressionType(expression, origin);
    if (type != null) {
      final result = _functionTypeReturn(type.type, type.origin, {});
      if (result != null) {
        return result;
      }
      if (type.type is GenericFunctionType) {
        return typeStatus((type.type as GenericFunctionType).returnType, type.origin);
      }
      if (type.type is NamedType && (type.type as NamedType).name.lexeme == 'dynamic') {
        return DynamicStatus.dynamicType;
      }
    }
    if (expression is SimpleIdentifier) {
      final value = _lookupValue(expression.name, expression, origin);
      if (value is FunctionDeclaration) {
        return functionReturnStatus(value, _owner(value, origin));
      }
      if (value is MethodDeclaration) {
        return methodReturnStatus(value, _owner(value, origin));
      }
      if (value is VariableDeclaration && value.initializer != null && value.initializer is FunctionExpression) {
        return bodyStatus((value.initializer! as FunctionExpression).body, _owner(value, origin));
      }
    }
    return _memberStatus(expression, 'call', origin, call: true);
  }

  DynamicStatus _invocationStatus(MethodInvocation invocation, CompilationUnitMember origin) {
    final sdkCall = _sdkInvocationTarget(invocation, origin);
    if (sdkCall != null) {
      final status = _sdkConstructorStatus(
        sdkCall.name,
        sdkCall.constructor,
        invocation.typeArguments,
        invocation.argumentList,
        origin,
        prefix: sdkCall.prefix,
      );
      if (status != null) {
        return status;
      }
    }
    final target = invocation.realTarget;
    final name = invocation.methodName.name;
    if (target == null) {
      final value = _lookupValue(name, invocation, origin);
      if (value is FunctionDeclaration) {
        return _withCallBindings(
          value,
          invocation.typeArguments,
          value.functionExpression.parameters,
          invocation.argumentList,
          origin,
          () => functionReturnStatus(value, _owner(value, origin)),
        );
      }
      if (value is MethodDeclaration) {
        return _withCallBindings(
          value,
          invocation.typeArguments,
          value.parameters,
          invocation.argumentList,
          origin,
          () => methodReturnStatus(value, _owner(value, origin)),
        );
      }
      if (value != null) {
        return _callValue(invocation.methodName, origin);
      }
      final declaration = _localDeclaration(origin, name);
      if (declaration != null) {
        return _constructorStatus(declaration, null, invocation.argumentList, origin, types: invocation.typeArguments);
      }
      return DynamicStatus.unknown;
    }
    if (target is SimpleIdentifier && _lookupValue(target.name, invocation, origin) == null) {
      final importedType = _localDeclaration(origin, name, prefix: target.name);
      if (importedType != null) {
        return _constructorStatus(importedType, null, invocation.argumentList, origin, types: invocation.typeArguments);
      }
      final declaration = _localDeclaration(origin, target.name);
      if (declaration != null) {
        if (declaration.constructors.any((constructor) => (constructor.name?.lexeme ?? 'new') == name)) {
          return _constructorStatus(declaration, name == 'new' ? null : name, invocation.argumentList, origin, types: invocation.typeArguments);
        }
        return _declaredMemberStatus(declaration, name, call: true, invocation: invocation);
      }
      final alias = _localAlias(origin, target.name);
      if (alias is GenericTypeAlias) {
        return _withBindings(alias, invocation.typeArguments?.arguments, origin, () => typeStatus(alias.type, alias));
      }
    }
    return _memberStatus(target, name, origin, call: true, invocation: invocation);
  }

  DynamicStatus _withCallBindings(
    AstNode declaration,
    TypeArgumentList? types,
    FormalParameterList? parameters,
    ArgumentList arguments,
    CompilationUnitMember origin,
    DynamicStatus Function() inspect,
  ) {
    final previous = _bindings;
    final previousRoots = _directDynamicBindings;
    _bindings = {...previous};
    _directDynamicBindings = {...previousRoots};
    try {
      final genericParameters = declaration.declaredTypeParameters;
      for (var i = 0; i < genericParameters.length; i++) {
        final generic = genericParameters[i];
        if (types != null && i < types.arguments.length) {
          _bindings[generic] = typeStatus(types.arguments[i], origin, nonNullable: false);
          _directDynamicBindings[generic] = _directDynamicType(types.arguments[i], origin);
          continue;
        }
        final inferred = <DynamicStatus>[];
        final inferredRoots = <bool?>[];
        var position = 0;
        for (final formal in parameters?.parameters ?? <FormalParameter>[]) {
          var type = formal.type;
          if (formal is FieldFormalParameter && declaration is CompilationUnitMember) {
            for (final field in declaration.fieldVariables) {
              if (field.name.lexeme == formal.name.lexeme && field.parent is VariableDeclarationList) {
                type = (field.parent! as VariableDeclarationList).type;
              }
            }
          }
          Expression? argument;
          if (formal.isNamed) {
            argument = arguments.arguments
                .whereType<NamedArgument>()
                .where((value) => value.name.lexeme == formal.name?.lexeme)
                .firstOrNull
                ?.argumentExpression;
          } else {
            final positional = arguments.arguments.whereType<Expression>().toList();
            if (position < positional.length) {
              argument = positional[position];
            }
            position++;
          }
          if (type is NamedType && type.importPrefix == null && type.name.lexeme == generic.name.lexeme && argument != null) {
            final status = _withNonNullableTypes(type.question != null, () => expressionStatus(argument!, origin));
            final nonNullable = _withNonNullableTypes(true, () => expressionStatus(argument!, origin));
            inferred.add(status);
            inferredRoots.add(
              status != DynamicStatus.dynamicType
                  ? false
                  : nonNullable == DynamicStatus.known
                  ? true
                  : nonNullable == DynamicStatus.dynamicType
                  ? false
                  : null,
            );
          }
        }
        _bindings[generic] = inferred.isEmpty
            ? generic.bound == null
                  ? _implicitDynamicStatus
                  : typeStatus(generic.bound, _owner(declaration, origin), nonNullable: false)
            : _combine(inferred);
        _directDynamicBindings[generic] = inferred.isEmpty
            ? _directDynamicType(generic.bound, _owner(declaration, origin))
            : inferredRoots.contains(true)
            ? true
            : inferredRoots.contains(null)
            ? null
            : false;
      }
      return inspect();
    } finally {
      _bindings = previous;
      _directDynamicBindings = previousRoots;
    }
  }

  DynamicStatus _constructorStatus(
    CompilationUnitMember declaration,
    String? name,
    ArgumentList arguments,
    CompilationUnitMember origin, {
    TypeArgumentList? types,
  }) {
    if (_ignoredTypeKeys.contains(declaration.name)) {
      return DynamicStatus.known;
    }
    if (types != null && _isIgnoredLiteralType(declaration.name, types)) {
      return DynamicStatus.known;
    }
    final constructor = declaration.constructors.where((constructor) => constructor.name?.lexeme == name).firstOrNull;
    return _withCallBindings(
      declaration,
      types,
      constructor?.parameters,
      arguments,
      origin,
      () => _combine(declaration.declaredTypeParameters.map((parameter) => _bindings[parameter] ?? DynamicStatus.unknown)),
    );
  }

  DynamicStatus? _sdkConstructorStatus(
    String name,
    String? constructor,
    TypeArgumentList? arguments,
    ArgumentList values,
    CompilationUnitMember origin, {
    String? prefix,
  }) {
    if (_nonNullableTypes) {
      return _withNonNullableTypes(false, () => _sdkConstructorStatus(name, constructor, arguments, values, origin, prefix: prefix));
    }
    final result = _sdkConstructorValue(name, constructor, arguments, values, origin, prefix: prefix);
    if (result == null) {
      return null;
    }
    if (_ignoredTypeKeys.contains(name)) {
      return DynamicStatus.known;
    }
    if (arguments != null) {
      if (_isIgnoredLiteralType(name, arguments)) {
        return DynamicStatus.known;
      }
      return _combine(arguments.arguments.map((type) => typeStatus(type, origin)));
    }
    final key = values.arguments.isEmpty ? null : _expressionKey(values.arguments.first.argumentExpression, origin);
    if (key != null && _ignoredTypeKeys.contains('$name<$key>')) {
      return DynamicStatus.known;
    }
    return _combine(result.arguments);
  }

  _SdkValue _scalar(DynamicStatus status) => _SdkValue(name: status == DynamicStatus.dynamicType ? 'dynamic' : 'value', arguments: [status]);

  _SdkValue _container(String name, _SdkValue element) => _SdkValue(name: name, arguments: [_combine(element.arguments)], element: element);

  _SdkValue _callbackResult(Expression? callback, List<_SdkValue> parameters, CompilationUnitMember origin) {
    if (callback == null) {
      return _scalar(DynamicStatus.unknown);
    }
    if (callback is! FunctionExpression) {
      return _scalar(_callValue(callback, origin));
    }
    final formals = callback.parameters?.parameters ?? <FormalParameter>[];
    final previousBindings = {..._callbackBindings};
    final previousValues = {..._callbackValues};
    try {
      for (var i = 0; i < formals.length && i < parameters.length; i++) {
        final formal = formals[i];
        if (formal.type == null) {
          _callbackBindings[formal] = _combine(parameters[i].arguments);
          _callbackValues[formal] = parameters[i];
        }
      }
      final body = callback.body;
      return (body is ExpressionFunctionBody ? _sdkValue(body.expression, origin) : null) ?? _scalar(bodyStatus(body, origin));
    } finally {
      _callbackBindings
        ..clear()
        ..addAll(previousBindings);
      _callbackValues
        ..clear()
        ..addAll(previousValues);
    }
  }

  _SdkValue? _sdkConstructorValue(
    String name,
    String? constructor,
    TypeArgumentList? types,
    ArgumentList values,
    CompilationUnitMember origin, {
    String? prefix,
  }) {
    if (!_isSdkType(origin, name, prefix)) {
      return null;
    }

    final positional = values.arguments.whereType<Expression>().toList();
    _SdkValue value(int index) => index >= positional.length
        ? _scalar(DynamicStatus.unknown)
        : _sdkValue(positional[index], origin) ?? _scalar(expressionStatus(positional[index], origin));
    _SdkValue element(int index) {
      final container = value(index);
      return container.element ?? _scalar(container.arguments.firstOrNull ?? DynamicStatus.unknown);
    }

    _SdkValue callback(int index) => _callbackResult(index < positional.length ? positional[index] : null, [_scalar(DynamicStatus.known)], origin);
    const dynamicType = DynamicStatus.dynamicType;
    _SdkValue? result;
    if (name == 'MapEntry' && constructor == null) {
      result = _SdkValue(name: name, arguments: [_combine(value(0).arguments), _combine(value(1).arguments)]);
    } else if (name == 'Future') {
      final item = switch (constructor) {
        'value' => value(0),
        'sync' || 'microtask' || null => callback(0),
        'delayed' => callback(1),
        'error' => _scalar(dynamicType),
        'any' || 'wait' => element(0),
        _ => null,
      };
      if (item != null) {
        final flattened = item.name == 'Future' ? item.element ?? _scalar(_combine(item.arguments)) : item;
        result = _container(name, constructor == 'wait' ? _container('List', flattened) : flattened);
      }
    } else if (name == 'Stream' && {'value', 'empty', 'error', 'fromIterable'}.contains(constructor)) {
      result = _container(
        name,
        constructor == 'value'
            ? value(0)
            : constructor == 'fromIterable'
            ? element(0)
            : _scalar(dynamicType),
      );
    } else if ({'List', 'Set', 'Iterable'}.contains(name)) {
      final item = switch (constructor) {
        'from' || 'empty' || 'identity' => _scalar(dynamicType),
        'of' => element(0),
        'unmodifiable' => name == 'List' ? _scalar(dynamicType) : element(0),
        'filled' => value(1),
        'generate' => callback(1),
        null when name == 'Set' => _scalar(dynamicType),
        _ => null,
      };
      if (item != null) {
        result = _container(name, item);
      }
    } else if (name == 'Map') {
      final arguments = switch (constructor) {
        null || 'from' || 'identity' || 'fromIterable' || 'unmodifiable' => [dynamicType, dynamicType],
        'of' => value(0).name == 'Map' ? value(0).arguments : [DynamicStatus.unknown, DynamicStatus.unknown],
        'fromEntries' => element(0).name == 'MapEntry' ? element(0).arguments : [DynamicStatus.unknown, DynamicStatus.unknown],
        'fromIterables' => [_combine(element(0).arguments), _combine(element(1).arguments)],
        _ => null,
      };
      if (arguments != null) {
        result = _SdkValue(name: name, arguments: arguments);
      }
    }
    if (result == null || types == null) {
      return result;
    }
    final arguments = types.arguments.map((type) => typeStatus(type, origin)).toList();
    final explicit = _SdkValue(
      name: name,
      arguments: arguments,
      element: types.arguments.length == 1 ? _sdkTypeValue(types.arguments.first, origin) ?? _scalar(arguments.first) : null,
    );
    return name == 'Future' && constructor == 'wait' ? _container('Future', _container('List', explicit.element!)) : explicit;
  }

  ({TypeAnnotation type, CompilationUnitMember origin})? _expressionType(Expression expression, CompilationUnitMember origin) {
    if (!_typeActive.add(expression)) {
      return null;
    }
    try {
      if (expression is ParenthesizedExpression) {
        return _expressionType(expression.expression, origin);
      }
      if (expression is AsExpression) {
        return (type: expression.type, origin: origin);
      }
      if (expression is InstanceCreationExpression) {
        return (type: expression.constructorName.type, origin: origin);
      }
      AstNode? value;
      if (expression is SimpleIdentifier) {
        value = _lookupValue(expression.name, expression, origin);
      }
      if (expression is MethodInvocation && expression.target == null) {
        value = _lookupValue(expression.methodName.name, expression, origin);
        if (value is FunctionDeclaration && value.returnType != null) {
          return (type: value.returnType!, origin: _owner(value, origin));
        }
        if (value is MethodDeclaration && value.returnType != null) {
          return (type: value.returnType!, origin: _owner(value, origin));
        }
        return null;
      }
      if (value is VariableDeclaration) {
        final list = value.parent;
        final owner = _owner(value, origin);
        if (list is VariableDeclarationList && list.type != null) {
          return (type: list.type!, origin: owner);
        }
        if (value.initializer != null) {
          return _expressionType(value.initializer!, owner);
        }
      }
      if (value is FormalParameter) {
        final type = value.type;
        if (type != null) {
          return (type: type, origin: _owner(value, origin));
        }
      }
      return null;
    } finally {
      _typeActive.remove(expression);
    }
  }

  // Keep the container shape separate from the status of its type arguments:
  // Iterable<dynamic>.length is int, while its first element is dynamic.
  _SdkValue? _sdkValue(Expression expression, CompilationUnitMember origin) {
    if (!_sdkActive.add(expression)) {
      return null;
    }
    try {
      return _inferSdkValue(expression, origin);
    } finally {
      _sdkActive.remove(expression);
    }
  }

  _SdkValue? _inferSdkValue(Expression expression, CompilationUnitMember origin) {
    if (expression is ParenthesizedExpression) {
      return _sdkValue(expression.expression, origin);
    }
    if (expression is CascadeExpression) {
      return _sdkValue(expression.target, origin);
    }
    if (expression is InstanceCreationExpression) {
      final type = expression.constructorName.type;
      final value = _sdkConstructorValue(
        type.name.lexeme,
        expression.constructorName.name?.name,
        type.typeArguments,
        expression.argumentList,
        origin,
        prefix: type.importPrefix?.name.lexeme,
      );
      if (value != null) {
        return value;
      }
    }
    if (expression is MethodInvocation) {
      final call = _sdkInvocationTarget(expression, origin);
      if (call != null) {
        final value = _sdkConstructorValue(
          call.name,
          call.constructor,
          expression.typeArguments,
          expression.argumentList,
          origin,
          prefix: call.prefix,
        );
        if (value != null) {
          return value;
        }
      }
    }
    if (expression is SimpleIdentifier) {
      final value = _lookupValue(expression.name, expression, origin);
      if (value is FormalParameter && value.type == null) {
        final contextual = _callbackValues[value];
        if (contextual != null) {
          return contextual;
        }
      }
      if (value is VariableDeclaration &&
          value.parent is VariableDeclarationList &&
          (value.parent! as VariableDeclarationList).type == null &&
          value.initializer != null) {
        return _sdkValue(value.initializer!, _owner(value, origin));
      }
    }
    if (expression is ListLiteral) {
      final type = expression.typeArguments?.arguments.firstOrNull;
      return _SdkValue(
        name: 'List',
        arguments: [if (type == null) expressionStatus(expression, origin) else typeStatus(type, origin)],
        element: type == null ? null : _sdkTypeValue(type, origin),
      );
    }
    final (target, name, invocation) = switch (expression) {
      PropertyAccess() => (expression.realTarget, expression.propertyName.name, null),
      PrefixedIdentifier() => (expression.prefix, expression.identifier.name, null),
      MethodInvocation() => (expression.realTarget, expression.methodName.name, expression),
      _ => (null, '', null),
    };
    if (target != null) {
      final receiver = _sdkValue(target, origin);
      if (receiver != null) {
        return _sdkMember(receiver, name, origin, invocation: invocation);
      }
    }
    final reference = _expressionType(expression, origin);
    if (reference == null || reference.type is! NamedType) {
      return null;
    }
    return _sdkTypeValue(reference.type, reference.origin);
  }

  ({String name, String? constructor, String? prefix})? _sdkInvocationTarget(MethodInvocation invocation, CompilationUnitMember origin) {
    final target = invocation.realTarget;
    if (target is PrefixedIdentifier && _lookupValue(target.prefix.name, invocation, origin) == null) {
      return (name: target.identifier.name, constructor: invocation.methodName.name, prefix: target.prefix.name);
    }
    if (target is SimpleIdentifier && _lookupValue(target.name, invocation, origin) == null) {
      if (_isSdkType(origin, invocation.methodName.name, target.name)) {
        return (name: invocation.methodName.name, constructor: null, prefix: target.name);
      }
      return (name: target.name, constructor: invocation.methodName.name, prefix: null);
    }
    if (target == null && _lookupValue(invocation.methodName.name, invocation, origin) == null) {
      return (name: invocation.methodName.name, constructor: null, prefix: null);
    }
    return null;
  }

  _SdkValue? _sdkTypeValue(TypeAnnotation annotation, CompilationUnitMember origin) {
    if (annotation is! NamedType) {
      return null;
    }
    final type = annotation;
    final prefix = type.importPrefix?.name.lexeme;
    if (!_isSdkType(origin, type.name.lexeme, prefix)) {
      return null;
    }
    final nameOfType = type.name.lexeme;
    if (!{'List', 'Set', 'Iterable', 'Iterator', 'Map', 'MapEntry', 'Future', 'Stream', 'StreamSubscription'}.contains(nameOfType)) {
      return null;
    }
    final arguments = type.typeArguments?.arguments;
    return _SdkValue(
      name: nameOfType,
      arguments: arguments == null
          ? List.filled(nameOfType == 'Map' || nameOfType == 'MapEntry' ? 2 : 1, DynamicStatus.dynamicType)
          : [for (final argument in arguments) typeStatus(argument, origin)],
      element: arguments == null || arguments.length != 1 ? null : _sdkTypeValue(arguments.first, origin),
    );
  }

  _SdkValue? _sdkMember(_SdkValue target, String name, CompilationUnitMember origin, {MethodInvocation? invocation}) {
    final call = invocation != null;
    final args = target.arguments;
    _SdkValue collection(String type, DynamicStatus element) => _SdkValue(name: type, arguments: [element], element: target.element);
    final elementValue = target.element ?? _scalar(args.firstOrNull ?? DynamicStatus.unknown);
    const known = _SdkValue(name: 'value', arguments: []);
    final iterable = {'List', 'Set', 'Iterable'}.contains(target.name);
    final stream = target.name == 'Stream';
    final future = target.name == 'Future';
    _SdkValue explicitOrCallback(int index, List<_SdkValue> parameters) {
      final explicit = invocation?.typeArguments?.arguments.firstOrNull;
      if (explicit != null) {
        return _sdkTypeValue(explicit, origin) ?? _scalar(typeStatus(explicit, origin));
      }
      final values = invocation?.argumentList.arguments;
      final result = _callbackResult(values != null && index < values.length ? values[index].argumentExpression : null, parameters, origin);
      return (stream || future) && result.name == 'Future' ? result.element ?? _scalar(_combine(result.arguments)) : result;
    }

    if (!call) {
      if (stream && {'first', 'last', 'single'}.contains(name)) {
        return _container('Future', elementValue);
      }
      if (stream && name == 'isBroadcast') {
        return known;
      }
      if (stream && {'length', 'isEmpty'}.contains(name)) {
        return _container('Future', known);
      }
      if (iterable && name == 'indexed') {
        return _container('Iterable', _SdkValue(name: 'Record', arguments: [DynamicStatus.known, args.first]));
      }
      if ((iterable || target.name == 'Map') && {'length', 'isEmpty', 'isNotEmpty'}.contains(name)) {
        return known;
      }
      if (iterable && {'first', 'last', 'single'}.contains(name)) {
        return elementValue;
      }
      if (iterable && name == 'iterator') {
        return collection('Iterator', args.first);
      }
      if (target.name == 'List' && name == 'reversed') {
        return collection('Iterable', args.first);
      }
      if (target.name == 'Iterator' && name == 'current') {
        return elementValue;
      }
      if (target.name == 'Map') {
        if (name == 'keys') {
          return collection('Iterable', args.first);
        }
        if (name == 'values') {
          return collection('Iterable', args.last);
        }
        if (name == 'entries') {
          return _SdkValue(
            name: 'Iterable',
            arguments: [_combine(args)],
            element: _SdkValue(name: 'MapEntry', arguments: args),
          );
        }
      }
      if (target.name == 'MapEntry' && {'key', 'value'}.contains(name)) {
        return _scalar(name == 'key' ? args.first : args.last);
      }
      return null;
    }
    if (target.name == 'Iterator' && name == 'moveNext') {
      return known;
    }
    if (future) {
      if ({'catchError', 'whenComplete', 'timeout'}.contains(name)) {
        return target;
      }
      if (name == 'asStream') {
        return _container('Stream', elementValue);
      }
      if (name == 'then') {
        return _container('Future', explicitOrCallback(0, [elementValue]));
      }
    }
    if (stream) {
      if ({'where', 'take', 'takeWhile', 'skip', 'skipWhile', 'distinct', 'handleError', 'timeout', 'asBroadcastStream'}.contains(name)) {
        return target;
      }
      if ({'firstWhere', 'lastWhere', 'singleWhere', 'elementAt', 'reduce'}.contains(name)) {
        return _container('Future', elementValue);
      }
      if (name == 'toList' || name == 'toSet') {
        return _container('Future', _container(name == 'toList' ? 'List' : 'Set', elementValue));
      }
      if (name == 'listen') {
        return _container('StreamSubscription', elementValue);
      }
      if (name == 'pipe') {
        return _container('Future', _scalar(DynamicStatus.dynamicType));
      }
      if (name == 'drain') {
        final explicit = invocation.typeArguments?.arguments.firstOrNull;
        return _container('Future', explicit == null ? _scalar(DynamicStatus.dynamicType) : _scalar(typeStatus(explicit, origin)));
      }
      if ({'any', 'every', 'contains', 'join', 'forEach'}.contains(name)) {
        return _container('Future', known);
      }
      if ({'map', 'asyncMap', 'expand', 'asyncExpand'}.contains(name)) {
        final result = explicitOrCallback(0, [elementValue]);
        final expanded = (name == 'expand' || name == 'asyncExpand') && invocation.typeArguments == null
            ? result.element ?? _scalar(_combine(result.arguments))
            : result;
        return _container('Stream', expanded);
      }
    }
    if ((stream || iterable) && name == 'fold') {
      final initial = invocation.argumentList.arguments.firstOrNull?.argumentExpression;
      final seed = initial == null ? _scalar(DynamicStatus.unknown) : _sdkValue(initial, origin) ?? _scalar(expressionStatus(initial, origin));
      final result = explicitOrCallback(1, [seed, elementValue]);
      return stream ? _container('Future', result) : result;
    }
    if (target.name == 'Set') {
      if (name == 'lookup') {
        return elementValue;
      }
      if ({'union', 'intersection', 'difference'}.contains(name)) {
        return target;
      }
    }
    if (target.name == 'List' && name == 'asMap') {
      return _SdkValue(name: 'Map', arguments: [DynamicStatus.known, args.first]);
    }
    if (target.name == 'Map' && name == 'map') {
      final explicit = invocation.typeArguments?.arguments;
      if (explicit != null) {
        return _SdkValue(name: 'Map', arguments: explicit.map((type) => typeStatus(type, origin)).toList());
      }
      final result = _callbackResult(invocation.argumentList.arguments.firstOrNull?.argumentExpression, args.map(_scalar).toList(), origin);
      return result.name == 'MapEntry' ? _SdkValue(name: 'Map', arguments: result.arguments) : null;
    }
    if (iterable) {
      if (name == 'reduce') {
        return elementValue;
      }
      if (name == 'whereType') {
        final explicit = invocation.typeArguments?.arguments.firstOrNull;
        return _container(
          'Iterable',
          explicit == null ? _scalar(DynamicStatus.dynamicType) : _sdkTypeValue(explicit, origin) ?? _scalar(typeStatus(explicit, origin)),
        );
      }
      if ({'any', 'every', 'contains', 'join', 'forEach'}.contains(name)) {
        return known;
      }
      if ({'firstWhere', 'lastWhere', 'singleWhere', 'elementAt'}.contains(name)) {
        return elementValue;
      }
      if (target.name == 'List' && {'removeAt', 'removeLast'}.contains(name)) {
        return elementValue;
      }
      if (name == 'toList' || target.name == 'List' && name == 'sublist') {
        return collection('List', args.first);
      }
      if (name == 'toSet') {
        return collection('Set', args.first);
      }
      if ({'where', 'skip', 'take', 'skipWhile', 'takeWhile', 'followedBy'}.contains(name) || target.name == 'List' && name == 'getRange') {
        return collection('Iterable', args.first);
      }
      if ({'map', 'expand'}.contains(name)) {
        final explicit = invocation.typeArguments?.arguments;
        if (explicit != null) {
          return _SdkValue(name: 'Iterable', arguments: [typeStatus(explicit.first, origin)], element: _sdkTypeValue(explicit.first, origin));
        }
        final result = _callbackResult(invocation.argumentList.arguments.firstOrNull?.argumentExpression, [elementValue], origin);
        return _container('Iterable', name == 'expand' ? result.element ?? _scalar(_combine(result.arguments)) : result);
      }
    }
    if (target.name == 'Map' && {'remove', 'putIfAbsent', 'update'}.contains(name)) {
      return _scalar(args.last);
    }
    if ((iterable || stream || target.name == 'Map') && name == 'cast') {
      return _SdkValue(
        name: target.name,
        element: invocation.typeArguments?.arguments.length == 1 ? _sdkTypeValue(invocation.typeArguments!.arguments.first, origin) : null,
        arguments: invocation.typeArguments == null
            ? List.filled(args.length, DynamicStatus.dynamicType)
            : [for (final type in invocation.typeArguments!.arguments) typeStatus(type, origin)],
      );
    }
    return null;
  }

  DynamicStatus _operatorStatus(Expression target, String operator, CompilationUnitMember origin) {
    final result = _memberStatus(target, operator, origin, call: true);
    if (result != DynamicStatus.unknown) {
      return result;
    }
    return expressionStatus(target, origin);
  }

  DeclaredVariablePattern? _patternVariable(AstNode pattern, String name) {
    if (pattern is DeclaredVariablePattern && pattern.name.lexeme == name) {
      return pattern;
    }
    for (final child in pattern.childEntities.whereType<AstNode>()) {
      final found = _patternVariable(child, name);
      if (found != null) {
        return found;
      }
    }
    return null;
  }

  DynamicStatus _patternVariableStatus(DeclaredVariablePattern pattern, CompilationUnitMember origin) {
    if (pattern.type != null) {
      return typeStatus(pattern.type, origin);
    }
    final declaration = pattern.thisOrAncestorOfType<PatternVariableDeclaration>();
    if (declaration == null) {
      return DynamicStatus.unknown;
    }
    final parent = pattern.parent;
    if (parent is PatternField && parent.parent is RecordPattern) {
      final record = parent.parent! as RecordPattern;
      final positional = record.fields.where((field) => field.name == null).toList();
      final name = parent.name == null ? '\$${positional.indexOf(parent) + 1}' : parent.name!.name?.lexeme ?? pattern.name.lexeme;
      final component = _recordComponent(declaration.expression, name, origin);
      if (component is TypeAnnotation) {
        return typeStatus(component, origin);
      }
      if (component is Expression) {
        return expressionStatus(component, origin);
      }
    }
    return expressionStatus(declaration.expression, origin);
  }

  DynamicStatus? _functionTypeReturn(TypeAnnotation type, CompilationUnitMember origin, Set<GenericTypeAlias> active) {
    if (type is GenericFunctionType) {
      return typeStatus(type.returnType, origin);
    }
    if (type is! NamedType) {
      return null;
    }
    final alias = _localAlias(origin, type.name.lexeme, prefix: type.importPrefix?.name.lexeme);
    if (alias is! GenericTypeAlias || !active.add(alias)) {
      return null;
    }
    try {
      DynamicStatus? result;
      _withBindings(alias, type.typeArguments?.arguments, origin, () {
        result = _functionTypeReturn(alias.type, alias, active);
        return result ?? DynamicStatus.unknown;
      });
      return result;
    } finally {
      active.remove(alias);
    }
  }

  AstNode? _recordComponent(Expression target, String name, CompilationUnitMember origin) {
    if (target is ParenthesizedExpression) {
      return _recordComponent(target.expression, name, origin);
    }
    final position = name.startsWith(r'$') ? int.tryParse(name.substring(1)) : null;
    if (target is RecordLiteral) {
      if (position != null) {
        final fields = target.fields.whereType<Expression>().toList();
        return position > 0 && position <= fields.length ? fields[position - 1] : null;
      }
      return target.fields.whereType<RecordLiteralNamedField>().where((field) => field.name.lexeme == name).firstOrNull?.fieldExpression;
    }
    final type = _expressionType(target, origin)?.type;
    if (type is RecordTypeAnnotation) {
      if (position != null) {
        return position > 0 && position <= type.positionalFields.length ? type.positionalFields[position - 1].type : null;
      }
      return type.namedFields?.fields.where((field) => field.name.lexeme == name).firstOrNull?.type;
    }
    if (target is SimpleIdentifier) {
      final value = _lookupValue(target.name, target, origin);
      if (value is VariableDeclaration && value.initializer != null && _active.add(value)) {
        try {
          return _recordComponent(value.initializer!, name, _owner(value, origin));
        } finally {
          _active.remove(value);
        }
      }
    }
    return null;
  }

  DynamicStatus _memberStatus(Expression target, String name, CompilationUnitMember origin, {bool call = false, MethodInvocation? invocation}) {
    if (target is ParenthesizedExpression) {
      return _memberStatus(target.expression, name, origin, call: call, invocation: invocation);
    }
    if (target is CascadeExpression) {
      return _memberStatus(target.target, name, origin, call: call, invocation: invocation);
    }
    final record = _recordComponent(target, name, origin);
    if (record != null) {
      return record is TypeAnnotation ? typeStatus(record, origin) : expressionStatus(record as Expression, origin);
    }
    if (target is SimpleIdentifier && _lookupValue(target.name, target, origin) == null) {
      final declaration = _localDeclaration(origin, target.name);
      if (declaration != null) {
        return _declaredMemberStatus(declaration, name, call: call, invocation: invocation);
      }
      final value = _importedValue(name, origin, prefix: target.name);
      if (value is FunctionDeclaration && call && invocation != null) {
        return _withCallBindings(
          value,
          invocation.typeArguments,
          value.functionExpression.parameters,
          invocation.argumentList,
          origin,
          () => functionReturnStatus(value, _owner(value, origin)),
        );
      }
      if (value != null && !call) {
        return _valueStatus(value, origin);
      }
    }
    // Object's concrete signatures also apply to dynamic receivers.
    if (call && name == 'toString' || !call && const {'hashCode', 'runtimeType'}.contains(name)) {
      return DynamicStatus.known;
    }
    final sdkTarget = _sdkValue(target, origin);
    if (sdkTarget != null) {
      final result = _sdkMember(sdkTarget, name, origin, invocation: invocation);
      if (result != null) {
        return result.name == 'dynamic' ? DynamicStatus.dynamicType : _combine(result.arguments);
      }
    }
    final targetType = _expressionType(target, origin)?.type;
    if ((targetType == null || targetType is NamedType && targetType.name.lexeme == 'dynamic') &&
        expressionStatus(target, origin) == DynamicStatus.dynamicType) {
      return DynamicStatus.dynamicType;
    }
    if (target is ThisExpression) {
      return _declaredMemberStatus(origin, name, call: call, invocation: invocation);
    }
    final reference = _expressionType(target, origin);
    if (reference == null) {
      if (target is MethodInvocation &&
          (target.target == null && _lookupValue(target.methodName.name, target, origin) == null ||
              target.target is SimpleIdentifier && _lookupValue((target.target! as SimpleIdentifier).name, target, origin) == null)) {
        final prefix = target.target is SimpleIdentifier ? (target.target! as SimpleIdentifier).name : null;
        final declaration = _localDeclaration(origin, target.methodName.name, prefix: prefix);
        if (declaration != null) {
          final constructor = declaration.constructors.where((constructor) => constructor.name == null).firstOrNull;
          return _withCallBindings(
            declaration,
            target.typeArguments,
            constructor?.parameters,
            target.argumentList,
            origin,
            () => _declaredMemberStatus(declaration, name, call: call, invocation: invocation),
          );
        }
      }
      if (target is SimpleIdentifier) {
        final value = _lookupValue(target.name, target, origin);
        if (value is VariableDeclaration && value.initializer != null && _active.add(value)) {
          try {
            return _memberStatus(value.initializer!, name, _owner(value, origin), call: call, invocation: invocation);
          } finally {
            _active.remove(value);
          }
        }
      }
      return DynamicStatus.unknown;
    }
    if (reference.type is! NamedType) {
      return DynamicStatus.unknown;
    }
    final type = reference.type as NamedType;
    if (type.name.lexeme == 'dynamic' && type.importPrefix == null) {
      return DynamicStatus.dynamicType;
    }
    return _inParent(type, reference.origin, (declaration) => _declaredMemberStatus(declaration, name, call: call, invocation: invocation));
  }

  DynamicStatus _declaredMemberStatus(
    CompilationUnitMember declaration,
    String name, {
    bool call = false,
    MethodInvocation? invocation,
    bool searchParents = true,
  }) {
    // Nested calls may inspect another member of the same mixin while binding
    // arguments. Guard the member use rather than blocking its whole owner.
    final key = (declaration: declaration, name: name, call: call, invocation: invocation);
    if (!_memberActive.add(key)) {
      return DynamicStatus.unknown;
    }
    try {
      {
        for (final field in declaration.fieldVariables) {
          if (field.name.lexeme == name) {
            if (call) {
              final list = field.parent;
              if (list is VariableDeclarationList && list.type != null) {
                return _functionTypeReturn(list.type!, declaration, {}) ?? DynamicStatus.unknown;
              }
              if (field.initializer != null) {
                return _callValue(field.initializer!, declaration);
              }
              return _implicitDynamicStatus;
            }
            return variableStatus(field, declaration);
          }
        }
      }
      for (final method in declaration.methods) {
        if (method.name.lexeme == name && !method.isSetter) {
          if (!call && !method.isGetter) {
            return _valueStatus(method, declaration);
          }
          if (invocation == null) {
            return methodReturnStatus(method, declaration);
          }
          return _withCallBindings(
            method,
            invocation.typeArguments,
            method.parameters,
            invocation.argumentList,
            _owner(invocation, declaration),
            () => methodReturnStatus(method, declaration),
          );
        }
      }
      for (final type in searchParents ? _syntax.memberParentsOf(declaration) : <NamedType>[]) {
        final status = _inParent(
          type,
          declaration,
          (parent) => _declaredMemberStatus(parent, name, call: call, invocation: invocation, searchParents: type.parent is! WithClause),
        );
        if (status != DynamicStatus.unknown) {
          return status;
        }
      }
      return DynamicStatus.unknown;
    } finally {
      _memberActive.remove(key);
    }
  }

  DynamicStatus _indexStatus(Expression? target, CompilationUnitMember origin) {
    if (target == null) {
      return DynamicStatus.unknown;
    }
    final reference = _expressionType(target, origin);
    if (reference != null && reference.type is NamedType) {
      final type = reference.type as NamedType;
      if (type.name.lexeme == 'dynamic') {
        return DynamicStatus.dynamicType;
      }
      final local = _localDeclaration(reference.origin, type.name.lexeme, prefix: type.importPrefix?.name.lexeme);
      if (local == null && {'List', 'Map'}.contains(type.name.lexeme)) {
        final arguments = type.typeArguments?.arguments;
        if (arguments == null) {
          return DynamicStatus.dynamicType;
        }
        return typeStatus(arguments.last, reference.origin);
      }
      return _inParent(type, reference.origin, (declaration) => _declaredMemberStatus(declaration, '[]', call: true));
    }
    if (target is ListLiteral) {
      final arguments = target.typeArguments?.arguments;
      return arguments != null ? typeStatus(arguments.first, origin) : _combine(target.elements.map((element) => _elementStatus(element, origin)));
    }
    if (target is SetOrMapLiteral && target.typeArguments?.arguments.length == 2) {
      return typeStatus(target.typeArguments!.arguments.last, origin);
    }
    if (target is SetOrMapLiteral && target.typeArguments == null) {
      if (target.elements.isEmpty) {
        return DynamicStatus.dynamicType;
      }
      return _combine(
        target.elements.map((element) => element is MapLiteralEntry ? expressionStatus(element.value, origin) : DynamicStatus.unknown),
      );
    }
    if (target is SimpleIdentifier) {
      final value = _lookupValue(target.name, target, origin);
      if (value is VariableDeclaration && value.initializer != null && _active.add(value)) {
        try {
          return _indexStatus(value.initializer, _owner(value, origin));
        } finally {
          _active.remove(value);
        }
      }
    }
    return DynamicStatus.unknown;
  }

  DynamicStatus _collectionStatus(String name, Iterable<CollectionElement> elements, CompilationUnitMember origin) {
    if (_ignoredTypeKeys.contains(name)) {
      return DynamicStatus.known;
    }
    final keys = <String>{};
    final values = <String>{};
    for (final element in elements) {
      if (element is MapLiteralEntry) {
        keys.add(_expressionKey(element.key, origin) ?? '?');
        values.add(_expressionKey(element.value, origin) ?? '?');
      } else if (element is Expression) {
        values.add(_expressionKey(element, origin) ?? '?');
      } else {
        values.add('?');
      }
    }
    if (values.length == 1 && !values.contains('?') && (name != 'Map' || keys.length == 1 && !keys.contains('?'))) {
      final key = name == 'Map' ? 'Map<${keys.single},${values.single}>' : '$name<${values.single}>';
      if (_ignoredTypeKeys.contains(key)) {
        return DynamicStatus.known;
      }
    }
    return _combine(elements.map((element) => _elementStatus(element, origin)));
  }

  String? _expressionKey(Expression expression, CompilationUnitMember origin) {
    if (expression is StringLiteral) {
      return 'String';
    }
    if (expression is IntegerLiteral) {
      return 'int';
    }
    if (expression is DoubleLiteral) {
      return 'double';
    }
    if (expression is BooleanLiteral) {
      return 'bool';
    }
    final reference = _expressionType(expression, origin);
    return reference?.type.toSource().replaceAll(_RegexPatterns.whitespace, '');
  }

  DynamicStatus _elementStatus(CollectionElement element, CompilationUnitMember origin) {
    if (element is NullAwareElement) {
      return expressionStatus(element.value, origin);
    }
    if (element is Expression) {
      return expressionStatus(element, origin);
    }
    if (element is MapLiteralEntry) {
      return _combine([expressionStatus(element.key, origin), expressionStatus(element.value, origin)]);
    }
    if (element is SpreadElement) {
      return expressionStatus(element.expression, origin);
    }
    if (element is IfElement) {
      return _combine([
        _elementStatus(element.thenElement, origin),
        if (element.elseElement != null) _elementStatus(element.elseElement!, origin),
      ]);
    }
    if (element is ForElement) {
      return _elementStatus(element.body, origin);
    }
    return DynamicStatus.unknown;
  }

  DynamicStatus bodyStatus(FunctionBody body, CompilationUnitMember origin) {
    if (body is ExpressionFunctionBody) {
      return expressionStatus(body.expression, origin);
    }
    if (body is! BlockFunctionBody) {
      return DynamicStatus.unknown;
    }
    Iterable<DynamicStatus> returns(AstNode node) sync* {
      if (node is FunctionExpression || node is FunctionDeclaration) {
        return;
      }
      if (node is ReturnStatement) {
        yield node.expression == null ? DynamicStatus.known : expressionStatus(node.expression!, origin);
        return;
      }
      if (node is YieldStatement) {
        yield expressionStatus(node.expression, origin);
        return;
      }
      for (final child in node.childEntities.whereType<AstNode>()) {
        yield* returns(child);
      }
    }

    return _combine(returns(body.block));
  }

  DynamicStatus methodReturnStatus(MethodDeclaration method, CompilationUnitMember origin) {
    if (method.returnType != null) {
      return typeStatus(method.returnType, origin);
    }
    if (!method.isStatic) {
      final inherited = _inheritedSignature(method, null, origin);
      if (inherited != null) {
        return inherited;
      }
    }
    if (method.isSetter || method.isOperator && method.name.lexeme == '[]=') {
      return DynamicStatus.known;
    }
    return _implicitDynamicStatus;
  }

  DynamicStatus parameterStatus(FormalParameter parameter, CompilationUnitMember origin, {ClassMember? member}) {
    final contextualStatus = _callbackBindings[parameter];
    if (contextualStatus != null) {
      return contextualStatus;
    }
    if (_isWildcardParameter(parameter)) {
      return DynamicStatus.known;
    }
    final suffix = parameter.functionTypedSuffix;
    if (suffix != null) {
      return _combine([
        if (parameter.type == null) DynamicStatus.dynamicType else typeStatus(parameter.type, origin),
        for (final nested in suffix.formalParameters.parameters) parameterStatus(nested, origin),
      ]);
    }
    final type = parameter.type;
    if (type != null) {
      return typeStatus(type, origin);
    }
    if (!_active.add(parameter)) {
      return DynamicStatus.unknown;
    }
    try {
      if (parameter is FieldFormalParameter) {
        for (final variable in origin.fieldVariables) {
          if (variable.name.lexeme == parameter.name.lexeme) {
            return variableStatus(variable, origin);
          }
        }
        return DynamicStatus.unknown;
      }
      if (parameter is SuperFormalParameter && member is ConstructorDeclaration && origin is ClassDeclaration) {
        final superclass = origin.extendsClause?.superclass;
        if (superclass == null) {
          return DynamicStatus.unknown;
        }
        return _inParent(superclass, origin, (parent) {
          final invocation = member.initializers.whereType<SuperConstructorInvocation>().firstOrNull;
          final constructorName = invocation?.constructorName?.name ?? '';
          final constructor = parent.constructors.where((candidate) => (candidate.name?.lexeme ?? '') == constructorName).firstOrNull;
          if (constructor == null) {
            return DynamicStatus.unknown;
          }
          final target = _matchingParameter(parameter, member.parameters.parameters, constructor.parameters.parameters);
          return target == null ? DynamicStatus.unknown : parameterStatus(target, parent, member: constructor);
        });
      }
      if (member is MethodDeclaration && !member.isStatic) {
        final inherited = _inheritedSignature(member, parameter, origin);
        if (inherited != null) {
          return inherited;
        }
      }
      return DynamicStatus.dynamicType;
    } finally {
      _active.remove(parameter);
    }
  }

  DynamicStatus _inParent(
    NamedType type,
    CompilationUnitMember origin,
    DynamicStatus Function(CompilationUnitMember) inspect, {
    DynamicStatus? Function(ReferenceTypeDeclaration)? referenceSignature,
  }) {
    final references = _referenceTypes.visible(origin, type.name.lexeme, prefix: type.importPrefix?.name.lexeme);
    if (references.isEmpty) {
      return DynamicStatus.unknown;
    }
    // Inspect every conditional alternative before combining statuses: callbacks
    // also record whether an inherited member was found.
    return _combine([for (final reference in references) _inParentAlternative(type, origin, reference, inspect, referenceSignature)]);
  }

  DynamicStatus _inParentAlternative(
    NamedType type,
    CompilationUnitMember origin,
    ReferenceTypeDeclaration reference,
    DynamicStatus Function(CompilationUnitMember) inspect,
    DynamicStatus? Function(ReferenceTypeDeclaration)? referenceSignature,
  ) {
    if (reference.library != null) {
      return referenceSignature?.call(reference) ?? DynamicStatus.unknown;
    }
    final parent = reference.declaration;
    if (parent is GenericTypeAlias && parent.type is NamedType) {
      if (!_active.add(parent)) {
        return DynamicStatus.unknown;
      }
      try {
        return _withBindings(
          parent,
          type.typeArguments?.arguments,
          origin,
          () => _inParent(parent.type as NamedType, parent, inspect),
          inferred: _mixinArgumentStatuses(type, origin, reference),
        );
      } finally {
        _active.remove(parent);
      }
    }
    if (parent is TypeAlias) {
      return DynamicStatus.unknown;
    }
    return _withBindings(
      parent,
      type.typeArguments?.arguments,
      origin,
      () => inspect(parent),
      inferred: _mixinArgumentStatuses(type, origin, reference),
    );
  }

  DynamicStatus? _inheritedSignature(MethodDeclaration method, FormalParameter? parameter, CompilationUnitMember origin) {
    final parents = _syntax.memberParentsOf(origin);
    if (parents.isEmpty) {
      return null;
    }
    final matches = <DynamicStatus>[];
    var inheritedFound = false;
    for (final type in parents) {
      final interface = type.parent is ImplementsClause || type.parent is MixinOnClause;
      if (inheritedFound && !interface) {
        continue;
      }
      var found = false;
      final status = _inParent(
        type,
        origin,
        (parent) {
          if (!_active.add(parent)) {
            return DynamicStatus.unknown;
          }
          try {
            final inherited = parent.methods
                .where(
                  (candidate) =>
                      candidate.name.lexeme == method.name.lexeme &&
                      !candidate.isStatic &&
                      candidate.isSetter == method.isSetter &&
                      candidate.isGetter == method.isGetter,
                )
                .firstOrNull;
            if (inherited == null) {
              if (type.parent is WithClause) {
                return DynamicStatus.unknown;
              }
              final ancestor = _inheritedSignature(method, parameter, parent);
              found |= ancestor != null;
              return ancestor ?? DynamicStatus.unknown;
            }
            found = true;
            if (parameter == null) {
              return methodReturnStatus(inherited, parent);
            }
            final target = _matchingParameter(parameter, method.parameters?.parameters ?? [], inherited.parameters?.parameters ?? []);
            return target == null ? DynamicStatus.unknown : parameterStatus(target, parent, member: inherited);
          } finally {
            _active.remove(parent);
          }
        },
        referenceSignature: (reference) {
          final arguments =
              _mixinArgumentStatuses(type, origin, reference)?.statuses ??
              type.typeArguments?.arguments.map((argument) => typeStatus(argument, origin)).toList();
          final status = _referenceSignatures.inheritedSignature(reference, arguments, method, parameter, searchParents: type.parent is! WithClause);
          found |= status != null;
          return status;
        },
      );
      if (found) {
        matches.add(status);
        inheritedFound |= !interface;
      }
    }
    // Interface return inference selects a more precise signature when a
    // concrete return and dynamic both apply. Parameter inference is contravariant.
    return matches.isEmpty
        ? null
        : parameter == null && matches.contains(DynamicStatus.known)
        ? DynamicStatus.known
        : _combine(matches);
  }

  CompilationUnitMember? _localType(CompilationUnitMember origin, String name, {String? prefix}) {
    final references = _referenceTypes.visible(origin, name, prefix: prefix);
    if (references.length != 1 || references.single.library != null) {
      return null;
    }
    return references.single.declaration;
  }

  CompilationUnitMember? _localDeclaration(CompilationUnitMember origin, String name, {String? prefix}) {
    final declaration = _localType(origin, name, prefix: prefix);
    return declaration is TypeAlias ? null : declaration;
  }

  TypeAlias? _localAlias(CompilationUnitMember origin, String name, {String? prefix}) {
    final declaration = _localType(origin, name, prefix: prefix);
    return declaration is TypeAlias ? declaration : null;
  }
}

FormalParameter? _matchingParameter(FormalParameter parameter, List<FormalParameter> source, List<FormalParameter> target) {
  if (parameter.isNamed) {
    return target.where((candidate) => candidate.isNamed && candidate.name?.lexeme == parameter.name?.lexeme).firstOrNull;
  }
  final sourcePositional = source.where((candidate) => !candidate.isNamed).toList();
  final position = sourcePositional.indexOf(parameter);
  final targetPositional = target.where((candidate) => !candidate.isNamed).toList();
  return position < 0 || position >= targetPositional.length ? null : targetPositional[position];
}

void _addSignatureHeaderFindings(
  List<HeimdallValidationInfo> findings,
  HeimdallDeclaration subject,
  HeimdallProject project,
  _RawGenericTypeResolver resolver,
) {
  final declaration = subject.node;
  void inspect(TypeAnnotation type, String position) {
    if (resolver.typeStatus(type, declaration) != DynamicStatus.dynamicType) {
      return;
    }
    findings.add(
      HeimdallValidationInfo(
        filePath: subject.sourcePath,
        line: subject.sourceLocationAt(type.offset).line,
        message: '${declaration.name} has public dynamic $position: ${type.toSource()}',
      ),
    );
  }

  void visit(AstNode node) {
    if (node is FunctionBody || node is Expression || node is Annotation) {
      return;
    }
    if (node is TypeAnnotation && resolver.isIgnoredType(node)) {
      return;
    }
    if (node is ClassMember && !node.isPublic) {
      return;
    }
    if (node is FormalParameter && _isWildcardParameter(node)) {
      return;
    }
    if (node is FunctionDeclaration && node.functionExpression.typeParameters != null) {
      visit(node.functionExpression.typeParameters!);
    }
    if (node is PrimaryConstructorDeclaration) {
      final name = node.constructorName?.name.lexeme ?? 'new';
      if (!name.startsWith('_')) {
        _addParameterFindings(
          findings,
          project: project,
          origin: declaration,
          rawGenericTypes: resolver,
          filePath: subject.sourcePath,
          lineFor: (parameter) => subject.sourceLocationAt(parameter.offset).line,
          ownerName: _constructorDisplayName(declaration, name),
          parameters: node.formalParameters.parameters,
        );
      }
    }
    if (node is TypeParameter && node.bound != null) {
      inspect(node.bound!, 'type parameter bound');
    }
    if (node is ExtendsClause || node is ImplementsClause || node is WithClause || node is MixinOnClause || node is ExtensionOnClause) {
      for (final type in node.childEntities.whereType<TypeAnnotation>()) {
        inspect(type, 'supertype or extension target');
      }
    }
    node.childEntities.whereType<AstNode>().forEach(visit);
  }

  visit(declaration);
  if (declaration is ClassTypeAlias) {
    inspect(declaration.superclass, 'supertype');
  }
}
