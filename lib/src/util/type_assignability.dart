import 'package:heimdall_test/src/core.dart';
import 'package:heimdall_test/src/util/extension/type_syntax/named_type_extension.dart';
import 'package:heimdall_test/src/util/extension_applicability.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

abstract final class _RegexPatterns {
  static final typeReferenceSeparator = RegExp(r'[^\w$]+');
}

/// Shared type inference and assignability algorithms used by AST extensions.
final class TypeAssignability {
  /// Shared scoped lookup, excluding lexical type parameters from type names.
  @internal
  static ReferenceTypeDeclaration? referenceFor(TypeUse type, HeimdallProject project) => _reference(type, project);

  /// Binds explicit arguments or recursively evaluated default bounds.
  @internal
  static Map<String, TypeUse> bindingsFor(TypeUse type, ReferenceTypeDeclaration reference) => _bindings(type, reference);

  /// Completes omitted generic arguments, including forward and recursive bounds.
  @internal
  static Map<String, TypeUse> instantiateParameters(
    List<TypeParameter> formals,
    Map<String, TypeUse> known,
    CompilationUnitMember source, {
    ReferenceLibrary? library,
  }) => _instantiateParameters(formals, known, source, library: library);

  /// Infers extension arguments using the same nominal types, substitutions and
  /// assignability rules as class relationship queries. Unknown inference fails
  /// conservatively instead of treating unbound parameters as arbitrary types.
  static ExtensionApplicability? applicabilityFor(
    ExtensionDeclaration extension,
    CompilationUnitMember actualSource,
    String actual,
    HeimdallProject project,
  ) {
    final annotation = extension.onClause?.extendedType;
    if (annotation == null) {
      return null;
    }
    final receiver = TypeUse.parse(actual, actualSource);
    final pattern = TypeUse.fromAnnotation(annotation, extension);
    final formals = extension.typeParameters?.typeParameters ?? <TypeParameter>[];
    final names = formals.map((formal) => formal.name.lexeme).toSet();
    final bindings = <String, TypeUse>{};

    bool infer(TypeUse value, TypeUse expected, Set<String> visited) {
      if (expected.source == extension && names.contains(expected.name) && expected.arguments.isEmpty) {
        final previous = bindings[expected.name];
        if (previous != null && !_assignable(value, previous, project, {}, allowDynamicDowncast: false)) {
          if (!_assignable(previous, value, project, {}, allowDynamicDowncast: false)) {
            return false;
          }
        } else if (previous != null) {
          return true;
        }
        bindings[expected.name] = value;
        return true;
      }
      final key = '${value.comparisonKey}->${expected.comparisonKey}';
      if (!visited.add(key)) {
        return false;
      }
      final reference = _reference(value, project);
      final expectedReference = _reference(expected, project);
      final declaration = reference?.declaration;
      final expectedDeclaration = expectedReference?.declaration;
      if (declaration is GenericTypeAlias) {
        return infer(_annotation(declaration.type, reference!).substitute(_bindings(value, reference)), expected, visited);
      }
      if (expectedDeclaration is GenericTypeAlias) {
        return infer(
          value,
          _annotation(expectedDeclaration.type, expectedReference!).substitute(_bindings(expected, expectedReference)),
          visited,
        );
      }
      final same = _sameType(value, expected, reference, expectedReference, project);
      if (same) {
        if (expected.arguments.isEmpty) {
          return true;
        }
        final arguments = value.arguments;
        final instantiated = arguments.isEmpty && declaration != null ? _bindings(value, reference!).values.toList() : arguments;
        return instantiated.length == expected.arguments.length &&
            List.generate(
              instantiated.length,
              (index) => infer(instantiated[index], expected.arguments[index], {...visited}),
            ).every((matches) => matches);
      }
      if (declaration != null) {
        final arguments = _bindings(value, reference!);
        for (final parent in project.typeSyntax.parentsOf(declaration)) {
          final saved = {...bindings};
          if (infer(_annotation(parent, reference).substitute(arguments), expected, {...visited})) {
            return true;
          }
          bindings
            ..clear()
            ..addAll(saved);
        }
      }
      return !expected.text.split(_RegexPatterns.typeReferenceSeparator).any(names.contains) &&
          _assignable(value, expected, project, {}, allowDynamicDowncast: false);
    }

    if (formals.isNotEmpty && !infer(receiver, pattern, {})) {
      return null;
    }
    for (final formal in formals) {
      final bound = TypeUse.fromAnnotation(formal.bound, extension, fallback: 'Object?').substitute(bindings);
      final value = bindings[formal.name.lexeme] ?? bound;
      if (!_assignable(value, bound, project, {}, allowDynamicDowncast: false)) {
        return null;
      }
      bindings[formal.name.lexeme] = value;
    }
    final onType = pattern.substitute(bindings);
    return _assignable(receiver, onType, project, {}, allowDynamicDowncast: false) ? ExtensionApplicability(extension, onType, project) : null;
  }

  /// Compares instantiated types while retaining each argument's source scope.
  static bool isAssignableTypeUse(
    TypeUse actual,
    TypeUse expected,
    HeimdallProject project, {
    bool allowDynamicDowncast = true,
  }) => _assignable(actual, expected, project, {}, allowDynamicDowncast: allowDynamicDowncast);

  /// Checks instantiated types while carrying substitutions over hierarchy edges.
  static bool isAssignableTo(
    CompilationUnitMember source,
    String actual,
    String expected,
    HeimdallProject project, {
    CompilationUnitMember? actualSource,
  }) {
    return _assignable(TypeUse.parse(actual, actualSource ?? source), TypeUse.parse(expected, source), project, {});
  }

  /// Matches names through the same scoped declarations as exact type queries.
  /// [relationship] restricts traversal to superclass or mixin edges when set.
  static bool hasTypeNameWhere(
    CompilationUnitMember source,
    HeimdallProject project,
    bool Function(String) test, {
    String? relationship,
  }) {
    if (source is ExtensionDeclaration) {
      return false;
    }
    final visiting = <CompilationUnitMember>{};
    bool matches(TypeUse type, Set<CompilationUnitMember> aliases) {
      if (test(type.text) || test(type.name.split('.').last)) {
        return true;
      }
      final reference = _reference(type, project);
      final declaration = reference?.declaration;
      return declaration is GenericTypeAlias &&
          aliases.add(declaration) &&
          matches(_annotation(declaration.type, reference!).substitute(_bindings(type, reference)), aliases);
    }

    bool visit(TypeUse type, String? edgeKind, {bool includeSelf = true}) {
      if (includeSelf && matches(type, {})) {
        return true;
      }
      final reference = _reference(type, project);
      final declaration = reference?.declaration;
      if (declaration == null || !visiting.add(declaration)) {
        return false;
      }
      try {
        final bindings = _bindings(type, reference!);
        if (declaration is GenericTypeAlias) {
          return visit(_annotation(declaration.type, reference).substitute(bindings), edgeKind, includeSelf: includeSelf);
        }
        if (edgeKind == null) {
          // Preserve the implicit nominal supertypes of project declarations.
          if ((declaration is ClassDeclaration || declaration is MixinDeclaration || declaration is EnumDeclaration) && test('Object') ||
              declaration is EnumDeclaration && test('Enum')) {
            return true;
          }
          return project.typeSyntax.parentsOf(declaration).any((parent) => visit(_annotation(parent, reference).substitute(bindings), null));
        }
        final superclass = switch (declaration) {
          ClassDeclaration() => declaration.extendsClause?.superclass,
          ClassTypeAlias() => declaration.superclass,
          _ => null,
        };
        if (edgeKind == 'extends') {
          return superclass != null && visit(_annotation(superclass, reference).substitute(bindings), edgeKind);
        }
        for (final parent in project.typeSyntax.parentsOf(declaration)) {
          if (parent.parent is WithClause || edgeKind == 'implements' && parent.parent is ImplementsClause) {
            final use = _annotation(parent, reference).substitute(bindings);
            if (edgeKind == 'implements' ? visit(use, null) : matches(use, {})) {
              return true;
            }
          }
        }
        return superclass != null && visit(_annotation(superclass, reference).substitute(bindings), edgeKind, includeSelf: false);
      } finally {
        visiting.remove(declaration);
      }
    }

    return visit(TypeUse.parse(source.name, source), relationship, includeSelf: relationship == null);
  }

  /// Checks native members through scoped aliases and allowlisted ancestors.
  /// Native members take precedence over implicit extension members.
  static bool hasInstanceMember(TypeUse type, String name, HeimdallProject project) {
    final visiting = <CompilationUnitMember>{};
    bool visit(TypeUse type) {
      final reference = _reference(type, project);
      final declaration = reference?.declaration;
      if (declaration == null || !visiting.add(declaration)) {
        return false;
      }
      final bindings = _bindings(type, reference!);
      if (declaration is GenericTypeAlias) {
        return visit(_annotation(declaration.type, reference).substitute(bindings));
      }
      if (declaration.methods.any((method) => !method.isStatic && method.name.lexeme == name) ||
          declaration.fields.any((field) => !field.isStatic && field.fields.variables.any((variable) => variable.name.lexeme == name))) {
        return true;
      }
      if (project.typeSyntax.memberParentsOf(declaration).any((parent) => visit(_annotation(parent, reference).substitute(bindings)))) {
        return true;
      }
      if (declaration is ExtensionTypeDeclaration ||
          declaration is ExtensionDeclaration ||
          reference.library?.uri == 'dart:core' && declaration.name == 'Object') {
        return false;
      }
      final references = reference.library?.importer ?? project.referenceLibrariesFor(project.declarationOf(declaration).file);
      final core = references.library('dart:core');
      final object = core == null ? null : project.referenceTypes.inLibrary(core, 'Object').singleOrNull;
      return object != null && visit(TypeUse('Object', const [], false, object.declaration, library: object.library));
    }

    return visit(type);
  }

  /// Follows a declared relationship while preserving type arguments and scopes.
  static bool hasRelationship(CompilationUnitMember source, String expected, HeimdallProject project, {required String relationship}) {
    final target = TypeUse.parse(expected, source);
    final visiting = <CompilationUnitMember>{};
    TypeUse expand(TypeUse type) {
      var current = type;
      final seen = <CompilationUnitMember>{};
      while (true) {
        final reference = _reference(current, project);
        final declaration = reference?.declaration;
        if (declaration is! GenericTypeAlias || !seen.add(declaration)) {
          return current;
        }
        current = _annotation(declaration.type, reference!).substitute(_bindings(current, reference));
      }
    }

    bool matches(TypeUse type) {
      final expandedType = expand(type);
      final expandedTarget = expand(target);
      if (!_sameType(expandedType, expandedTarget, _reference(expandedType, project), _reference(expandedTarget, project), project)) {
        return false;
      }
      return expandedTarget.arguments.isEmpty ||
          (_assignable(expandedType, expandedTarget, project, {}, allowDynamicDowncast: false) &&
              _assignable(expandedTarget, expandedType, project, {}, allowDynamicDowncast: false));
    }

    bool visit(TypeUse type) {
      final expandedType = expand(type);
      final reference = _reference(expandedType, project);
      final declaration = reference?.declaration;
      if (declaration == null || !visiting.add(declaration)) {
        return false;
      }
      try {
        final bindings = _bindings(expandedType, reference!);
        TypeUse use(NamedType parent) => _annotation(parent, reference).substitute(bindings);
        final superclass = switch (declaration) {
          ClassDeclaration() => declaration.extendsClause?.superclass,
          ClassTypeAlias() => declaration.superclass,
          _ => null,
        };
        if (relationship == 'extends') {
          return superclass != null && (matches(use(superclass)) || visit(use(superclass)));
        }
        for (final clause in declaration.childEntities.whereType<AstNode>()) {
          if (clause is WithClause || relationship == 'implements' && clause is ImplementsClause) {
            for (final parent in clause.childEntities.whereType<NamedType>()) {
              final parentType = use(parent);
              if (matches(parentType) || relationship == 'implements' && _assignable(parentType, target, project, {}, allowDynamicDowncast: false)) {
                return true;
              }
            }
          }
        }
        return superclass != null && visit(use(superclass));
      } finally {
        visiting.remove(declaration);
      }
    }

    return visit(TypeUse.parse(source.name, source));
  }
}

List<ReferenceTypeDeclaration> _candidates(TypeUse type, HeimdallProject project) {
  if (_parameter(type, project) != null) {
    return const [];
  }
  final dot = type.name.indexOf('.');
  final prefix = dot < 0 ? null : type.name.substring(0, dot);
  final name = dot < 0 ? type.name : type.name.substring(dot + 1);
  return type.library == null
      ? project.referenceTypes.visible(type.source, name, prefix: prefix)
      : project.referenceTypes.inLibrary(type.library!, name, prefix: prefix);
}

ReferenceTypeDeclaration? _reference(TypeUse type, HeimdallProject project) {
  final candidates = _candidates(type, project);
  return candidates.length == 1 ? candidates.single : null;
}

TypeParameter? _parameter(TypeUse type, HeimdallProject project) =>
    type.parameter ??
    (type.annotation is NamedType ? project.typeSyntax.parameterOf(type.annotation! as NamedType) : null) ??
    type.source.declaredTypeParameterNamed(type.name);

TypeUse _annotation(TypeAnnotation? annotation, ReferenceTypeDeclaration reference, {String fallback = 'dynamic'}) =>
    TypeUse.fromAnnotation(annotation, reference.declaration, library: reference.library, fallback: fallback);

String? _sdkName(TypeUse type, ReferenceTypeDeclaration? reference, HeimdallProject project) {
  if (_parameter(type, project) != null) {
    return null;
  }
  if (reference?.library?.uri.startsWith('dart:') ?? false) {
    return reference!.declaration.name;
  }
  final pieces = type.name.split('.');
  if (pieces.last != 'Never' || pieces.length > 2) {
    return null;
  }
  final prefix = pieces.length == 2 ? pieces.first : null;
  final visible = type.library == null
      ? project.referenceTypes.isIntrinsicVisible(type.source, 'Never', 'dart:core', prefix: prefix)
      : project.referenceTypes.isIntrinsicVisibleInLibrary(type.library!, 'Never', 'dart:core', prefix: prefix);
  return visible ? 'Never' : null;
}

bool _sameType(TypeUse actual, TypeUse expected, ReferenceTypeDeclaration? reference, ReferenceTypeDeclaration? target, HeimdallProject project) {
  final parameter = _parameter(actual, project);
  final expectedParameter = _parameter(expected, project);
  if (parameter != null || expectedParameter != null) {
    return parameter != null && identical(parameter, expectedParameter);
  }
  if (reference != null && target != null) {
    return identical(reference.declaration, target.declaration);
  }
  if (_candidates(actual, project).length > 1 || _candidates(expected, project).length > 1) {
    return false;
  }
  if (reference != null || target != null) {
    // A bare name can select a project declaration from another source scope.
    // Consultation types require a resolved identity on both sides.
    final resolved = reference ?? target;
    final unresolved = reference == null ? actual : expected;
    if (resolved!.library != null || unresolved.library != null || unresolved.name.contains('.') || resolved.declaration.name != unresolved.name) {
      return false;
    }
    // Relationship queries use simple declaration names even when consumers
    // import exclusively with prefixes. Apply that convention symmetrically
    // to generic arguments, without choosing among homonymous prefixed types.
    final scope = project.libraryScopes.scopeOf(project.declarationOf(unresolved.source).file);
    final prefixed = {
      for (final import in scope.dependencies.whereType<ImportDirective>())
        if (import.prefix != null)
          for (final candidate in project.referenceTypes.visible(unresolved.source, unresolved.name, prefix: import.prefix!.name))
            candidate.declaration,
    };
    return prefixed.isEmpty || prefixed.length == 1 && prefixed.single == resolved.declaration;
  }
  final sdk = _sdkName(actual, reference, project);
  final expectedSdk = _sdkName(expected, target, project);
  return sdk != null || expectedSdk != null ? sdk != null && sdk == expectedSdk : actual.name == expected.name;
}

Map<String, TypeUse> _bindings(TypeUse type, ReferenceTypeDeclaration reference) {
  final formals = reference.declaration.declaredTypeParameters;
  return _instantiateParameters(
    formals,
    {for (var i = 0; i < formals.length && i < type.arguments.length; i++) formals[i].name.lexeme: type.arguments[i]},
    reference.declaration,
    library: reference.library,
  );
}

Map<String, TypeUse> _instantiateParameters(
  List<TypeParameter> formals,
  Map<String, TypeUse> known,
  CompilationUnitMember source, {
  ReferenceLibrary? library,
}) {
  final bindings = {...known};
  final evaluating = <String>{};
  TypeUse binding(String name) {
    if (bindings[name] case final value?) {
      return value;
    }
    if (!evaluating.add(name)) {
      return TypeUse.fromAnnotation(null, source, library: library);
    }
    final formal = formals.firstWhere((formal) => formal.name.lexeme == name);
    final bound = TypeUse.fromAnnotation(formal.bound, source, library: library);
    // Evaluate only referenced parameters, including forward and recursive bounds.
    final used = _referencedParameters(formal.bound).toSet();
    final result = bound.substitute({
      ...known,
      for (final parameter in formals)
        if (used.contains(parameter)) parameter.name.lexeme: binding(parameter.name.lexeme),
    });
    evaluating.remove(name);
    return bindings[name] = result;
  }

  return {for (final formal in formals) formal.name.lexeme: binding(formal.name.lexeme)};
}

Iterable<TypeParameter> _referencedParameters(AstNode? node) sync* {
  if (node == null) {
    return;
  }
  if (node is NamedType) {
    final parameter = node.lexicalTypeParameter;
    if (parameter != null) {
      yield parameter;
    }
  }
  for (final child in node.childEntities.whereType<AstNode>()) {
    yield* _referencedParameters(child);
  }
}

bool _assignable(TypeUse actual, TypeUse expected, HeimdallProject project, Set<String> visiting, {bool allowDynamicDowncast = true}) {
  final reference = _reference(actual, project);
  final expectedReference = _reference(expected, project);
  final declaration = reference?.declaration;
  final expectedDeclaration = expectedReference?.declaration;
  final key = '${actual.comparisonKey}->${expected.comparisonKey}';
  if (!visiting.add(key)) {
    return false;
  }
  try {
    if (declaration is ExtensionDeclaration || expectedDeclaration is ExtensionDeclaration) {
      return false;
    }
    if (declaration is GenericTypeAlias) {
      final expanded = _annotation(declaration.type, reference!).substitute(_bindings(actual, reference));
      return _assignable(
        expanded.withNullability(actual.nullable || expanded.nullable),
        expected,
        project,
        visiting,
        allowDynamicDowncast: allowDynamicDowncast,
      );
    }
    if (expectedDeclaration is GenericTypeAlias) {
      final expanded = _annotation(expectedDeclaration.type, expectedReference!).substitute(_bindings(expected, expectedReference));
      return _assignable(
        actual,
        expanded.withNullability(expected.nullable || expanded.nullable),
        project,
        visiting,
        allowDynamicDowncast: allowDynamicDowncast,
      );
    }
    final actualSdkName = _sdkName(actual, reference, project);
    final expectedSdkName = _sdkName(expected, expectedReference, project);
    final actualName = actualSdkName ?? actual.name;
    final expectedName = expectedSdkName ?? expected.name;
    final isActualSdkType = actualSdkName != null;
    final isExpectedSdkType = expectedSdkName != null;
    if (expected.name == 'dynamic' || expected.name == 'void') {
      return true;
    }
    if (isActualSdkType && actualName == 'Never' && !actual.nullable) {
      return true;
    }
    if (isExpectedSdkType && expectedName == 'FutureOr' && expected.arguments.length == 1) {
      final value = expected.arguments.single;
      final acceptsNull = expected.nullable || _acceptsNull(value, project, {});
      if (actual.nullable && !acceptsNull) {
        return false;
      }
      final valueTarget = value.withNullability(value.nullable || expected.nullable);
      if (_assignable(actual, valueTarget, project, visiting, allowDynamicDowncast: allowDynamicDowncast)) {
        return true;
      }
      if (isActualSdkType && actualName == 'FutureOr' && actual.arguments.length == 1) {
        return _assignable(actual.arguments.single, valueTarget, project, visiting, allowDynamicDowncast: false);
      }
      return _assignable(
        actual,
        TypeUse('Future', expected.arguments, acceptsNull, expectedReference!.declaration, library: expectedReference.library),
        project,
        visiting,
        allowDynamicDowncast: false,
      );
    }
    if ((actual.nullable || isActualSdkType && actualName == 'Null') && !(expected.nullable || isExpectedSdkType && expectedName == 'Null')) {
      return false;
    }
    if (isActualSdkType &&
        (actualName == 'Null' || actualName == 'Never' && actual.nullable) &&
        (expected.nullable || isExpectedSdkType && expectedName == 'Null')) {
      return true;
    }
    // A dynamic value permits actualName checked assignment, but dynamic type arguments
    // do not make Generic<dynamic> actualName subtype of Generic<String>.
    if (actual.name == 'dynamic' && !allowDynamicDowncast) {
      return isExpectedSdkType && expectedName == 'Object' && expected.nullable;
    }
    if (isExpectedSdkType && expectedName == 'Object' || actual.name == 'dynamic') {
      if (declaration is ExtensionTypeDeclaration && !expected.nullable) {
        return declaration.implementsClause?.interfaces.any(
              (type) => _assignable(_annotation(type, reference!).substitute(_bindings(actual, reference)), expected, project, visiting),
            ) ??
            false;
      }
      return actual.name != 'void';
    }
    final structural = _structuralAssignable(actual, expected, project, visiting, isExpectedSdkType ? expectedName : null);
    if (structural != null) {
      return structural;
    }
    final sameDeclaration = _sameType(actual, expected, reference, expectedReference, project);
    if (sameDeclaration) {
      if (expected.arguments.isEmpty) {
        return true;
      }
      final arguments = actual.arguments.isEmpty
          ? (declaration != null ? _bindings(actual, reference!).values.toList() : <TypeUse>[])
          : actual.arguments;
      return arguments.length == expected.arguments.length &&
          List.generate(
            arguments.length,
            (i) => _assignable(arguments[i], expected.arguments[i], project, {}, allowDynamicDowncast: false),
          ).every((matches) => matches);
    }
    if (declaration == null) {
      final parameter = _parameter(actual, project);
      if (parameter != null) {
        final bound = TypeUse.fromAnnotation(
          parameter.bound,
          actual.source,
          library: actual.library,
          fallback: 'Object?',
        ).substitute(actual.bindings);
        return _assignable(
          bound.withNullability(actual.nullable || bound.nullable),
          expected,
          project,
          visiting,
          allowDynamicDowncast: allowDynamicDowncast,
        );
      }
      return false;
    }
    final bindings = _bindings(actual, reference!);
    for (final parent in project.typeSyntax.parentsOf(declaration)) {
      if (_assignable(
        _annotation(parent, reference).substitute(bindings),
        expected,
        project,
        visiting,
        allowDynamicDowncast: allowDynamicDowncast,
      )) {
        return true;
      }
    }
    return declaration is EnumDeclaration && isExpectedSdkType && expectedName == 'Enum';
  } finally {
    visiting.remove(key);
  }
}

bool _acceptsNull(TypeUse type, HeimdallProject project, Set<CompilationUnitMember> visiting) {
  if (type.nullable || type.name == 'dynamic' || type.name == 'void') {
    return true;
  }
  final reference = _reference(type, project);
  final declaration = reference?.declaration;
  if (declaration is GenericTypeAlias && visiting.add(declaration)) {
    return _acceptsNull(_annotation(declaration.type, reference!).substitute(_bindings(type, reference)), project, visiting);
  }
  final sdk = _sdkName(type, reference, project);
  return sdk == 'Null' || sdk == 'FutureOr' && type.arguments.length == 1 && _acceptsNull(type.arguments.single, project, visiting);
}

TypeAnnotation? _structuralType(TypeUse type) {
  final annotation = type.annotation;
  return annotation is RecordTypeAnnotation || annotation is GenericFunctionType ? annotation : null;
}

bool? _structuralAssignable(TypeUse actual, TypeUse expected, HeimdallProject project, Set<String> visiting, String? expectedSdk) {
  final actualShape = _structuralType(actual);
  final expectedShape = _structuralType(expected);
  final actualBindings = {...actual.bindings};
  final expectedBindings = {...expected.bindings};
  bool check(TypeAnnotation? left, TypeAnnotation? right, {bool reverse = false}) => _assignable(
    TypeUse.fromAnnotation(
      left,
      reverse ? expected.source : actual.source,
      library: reverse ? expected.library : actual.library,
    ).substitute(reverse ? expectedBindings : actualBindings),
    TypeUse.fromAnnotation(
      right,
      reverse ? actual.source : expected.source,
      library: reverse ? actual.library : expected.library,
    ).substitute(reverse ? actualBindings : expectedBindings),
    project,
    visiting,
    allowDynamicDowncast: false,
  );
  if (actualShape is RecordTypeAnnotation) {
    if (expectedSdk == 'Record') {
      return true;
    }
    if (expectedShape is! RecordTypeAnnotation || actualShape.positionalFields.length != expectedShape.positionalFields.length) {
      return false;
    }
    for (var index = 0; index < actualShape.positionalFields.length; index++) {
      if (!check(actualShape.positionalFields[index].type, expectedShape.positionalFields[index].type)) {
        return false;
      }
    }
    final named = {for (final field in actualShape.namedFields?.fields ?? <RecordTypeAnnotationNamedField>[]) field.name.lexeme: field.type};
    final target = expectedShape.namedFields?.fields ?? <RecordTypeAnnotationNamedField>[];
    return named.length == target.length &&
        target.every((field) => named.containsKey(field.name.lexeme) && check(named[field.name.lexeme], field.type));
  }
  if (actualShape is GenericFunctionType) {
    if (expectedSdk == 'Function') {
      return true;
    }
    if (expectedShape is! GenericFunctionType) {
      return false;
    }
    final actualTypeParameters = actualShape.typeParameters?.typeParameters ?? <TypeParameter>[];
    final expectedTypeParameters = expectedShape.typeParameters?.typeParameters ?? <TypeParameter>[];
    if (actualTypeParameters.length != expectedTypeParameters.length) {
      return false;
    }
    for (var index = 0; index < actualTypeParameters.length; index++) {
      final binding = TypeUse.forParameter(actualTypeParameters[index], actual.source, actualBindings, library: actual.library);
      actualBindings[actualTypeParameters[index].name.lexeme] = binding;
      expectedBindings[expectedTypeParameters[index].name.lexeme] = binding;
    }
    for (var index = 0; index < actualTypeParameters.length; index++) {
      final actualBound = TypeUse.fromAnnotation(
        actualTypeParameters[index].bound,
        actual.source,
        library: actual.library,
        fallback: 'Object?',
      ).substitute(actualBindings);
      final expectedBound = TypeUse.fromAnnotation(
        expectedTypeParameters[index].bound,
        expected.source,
        library: expected.library,
        fallback: 'Object?',
      ).substitute(expectedBindings);
      if (!_assignable(actualBound, expectedBound, project, visiting, allowDynamicDowncast: false) ||
          !_assignable(expectedBound, actualBound, project, visiting, allowDynamicDowncast: false)) {
        return false;
      }
    }
    if (!check(actualShape.returnType, expectedShape.returnType)) {
      return false;
    }
    final actualPositional = actualShape.parameters.parameters.where((parameter) => parameter.isPositional).toList();
    final expectedPositional = expectedShape.parameters.parameters.where((parameter) => parameter.isPositional).toList();
    if (actualPositional.length < expectedPositional.length ||
        actualPositional.where((parameter) => parameter.isRequiredPositional).length >
            expectedPositional.where((parameter) => parameter.isRequiredPositional).length) {
      return false;
    }
    for (var index = 0; index < expectedPositional.length; index++) {
      if (!check(expectedPositional[index].type, actualPositional[index].type, reverse: true)) {
        return false;
      }
    }
    final actualNamed = {
      for (final parameter in actualShape.parameters.parameters.where((parameter) => parameter.isNamed)) parameter.name?.lexeme: parameter,
    };
    final expectedNamed = {
      for (final parameter in expectedShape.parameters.parameters.where((parameter) => parameter.isNamed)) parameter.name?.lexeme: parameter,
    };
    return actualNamed.values
            .where((parameter) => parameter.isRequiredNamed)
            .every((parameter) => expectedNamed[parameter.name?.lexeme]?.isRequiredNamed ?? false) &&
        expectedNamed.entries.every(
          (entry) => actualNamed.containsKey(entry.key) && check(entry.value.type, actualNamed[entry.key]!.type, reverse: true),
        );
  }
  return expectedShape is GenericFunctionType || expectedShape is RecordTypeAnnotation ? false : null;
}
