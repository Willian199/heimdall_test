import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/library/signatures/raw_generic_type_resolver.dart';
import 'package:heimdall_test/src/library/signatures/signature_type_inference.dart';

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
  /// Uses [PathMatcher.pathMatches]; a pattern without `.dart` is also tried with `.dart`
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
    final ignoredTypeKeys = {for (final type in ignoredTypes) signatureTypeKey(type)};
    final externalTypeNames = externalGenericTypeNames.toSet();

    return HeimdallRule(
      descriptionPrefix: 'public signatures',
      selector: (project) => project.declarations.where(
        (declaration) =>
            (declaration.node is TopLevelVariableDeclaration
                ? (declaration.node as TopLevelVariableDeclaration).variables.variables.any((variable) => !variable.name.lexeme.startsWith('_'))
                : declaration.isPublic) &&
            PathMatcher.pathMatches(declaration.relativePath, pathPattern) &&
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
        final resolver = RawGenericTypeResolver(
          project,
          item,
          ignoredTypeKeys,
          externalTypeNames,
        );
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
  final normalizedPattern = PathMatcher.normalizePath(pattern);

  if (PathMatcher.pathMatches(relativePath, normalizedPattern)) {
    return true;
  }

  if (normalizedPattern.endsWith('.dart')) {
    return false;
  }

  return PathMatcher.pathMatches(relativePath, '$normalizedPattern.dart');
}

List<HeimdallValidationInfo> _publicDynamicSignatureFindings(
  HeimdallDeclaration subject,
  HeimdallProject project,
  RawGenericTypeResolver rawGenericTypes, {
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

  for (final field in subject.fields) {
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

  for (final method in subject.methods) {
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

  for (final constructor in subject.constructors) {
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
  required RawGenericTypeResolver rawGenericTypes,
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
  required RawGenericTypeResolver rawGenericTypes,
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
  required RawGenericTypeResolver rawGenericTypes,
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
  required RawGenericTypeResolver rawGenericTypes,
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
  required RawGenericTypeResolver rawGenericTypes,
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
  required RawGenericTypeResolver rawGenericTypes,
  ClassMember? member,
}) => rawGenericTypes.parameterStatus(parameter, origin, member: member) == DynamicStatus.dynamicType;
String _constructorDisplayName(CompilationUnitMember declaration, String? name) {
  return name == null || name == 'new' ? declaration.name : '${declaration.name}.$name';
}

bool _typeContainsPublicDynamic(
  TypeAnnotation? type, {
  required HeimdallProject project,
  required CompilationUnitMember origin,
  required RawGenericTypeResolver rawGenericTypes,
}) => rawGenericTypes.typeStatus(type, origin) == DynamicStatus.dynamicType;

void _addSignatureHeaderFindings(
  List<HeimdallValidationInfo> findings,
  HeimdallDeclaration subject,
  HeimdallProject project,
  RawGenericTypeResolver resolver,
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

    if (node is FormalParameter && isSignatureWildcard(node)) {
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
