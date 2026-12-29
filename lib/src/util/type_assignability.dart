import 'package:heimdall_test/src/core.dart';
import 'package:heimdall_test/src/util/analysis/assignability_path.dart';
import 'package:heimdall_test/src/util/analysis/type_relations.dart';
import 'package:heimdall_test/src/util/analysis/written_type.dart';
import 'package:heimdall_test/src/util/extension/static_types/compilation_unit_member_extension.dart';
import 'package:heimdall_test/src/util/extension_applicability.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

abstract final class _RegexPatterns {
  static final typeReferenceSeparator = RegExp(r'[^\w$]+');
}

/// Shared type inference and assignability algorithms used by AST extensions.
final class TypeAssignability {
  /// Expands scoped aliases afresh, rejecting malformed or cyclic definitions.
  @internal
  static TypeUse? expandAliases(TypeUse type, HeimdallProject project) => TypeRelations.expandRelationshipAlias(type, project);

  /// Whether the scoped type admits null, including generic bounds and unions.
  @internal
  static bool acceptsNull(TypeUse type, HeimdallProject project) => TypeRelations.acceptsNull(type, project, {});

  /// Shared scoped lookup, excluding lexical type parameters from type names.
  @internal
  static ReferenceTypeDeclaration? referenceFor(TypeUse type, HeimdallProject project) => TypeRelations.reference(type, project);

  /// Binds explicit arguments or recursively evaluated default bounds.
  @internal
  static Map<String, TypeUse> bindingsFor(TypeUse type, ReferenceTypeDeclaration reference) => TypeRelations.bindings(type, reference);

  /// Completes omitted generic arguments, including forward and recursive bounds.
  @internal
  static Map<String, TypeUse> instantiateParameters(
    List<TypeParameter> formals,
    Map<String, TypeUse> known,
    CompilationUnitMember source, {
    ReferenceLibrary? library,
  }) => TypeRelations.instantiateParameters(formals, known, source, library: library);

  /// Infers extension arguments using the same nominal types, substitutions and
  /// assignability rules as class relationship queries. Unknown inference fails
  /// conservatively instead of treating unbound parameters as arbitrary types.
  static ExtensionApplicability? applicabilityFor(
    ExtensionDeclaration extension,
    CompilationUnitMember actualSource,
    String actual,
    HeimdallProject project,
  ) {
    return extensionMatch(extension, TypeUse.parse(text: actual, source: actualSource), project)?.match;
  }

  /// Keeps the actual receiver and the extension in their own namespaces.
  @internal
  static ({ExtensionApplicability match, Map<String, TypeUse> bindings})? extensionMatch(
    ExtensionDeclaration extension,
    TypeUse receiver,
    HeimdallProject project, {
    ReferenceLibrary? library,
  }) {
    final annotation = extension.onClause?.extendedType;

    if (annotation == null) {
      return null;
    }

    final pattern = TypeUse.fromAnnotation(annotation: annotation, source: extension, library: library);
    final formals = extension.typeParameters?.typeParameters ?? <TypeParameter>[];
    final names = formals.map((formal) => formal.name.lexeme).toSet();
    final bindings = <String, TypeUse>{};

    bool infer(TypeUse input, TypeUse expected, Set<(ReferenceTypeDeclaration, String)> visited) {
      if (expected.source == extension && names.contains(expected.name) && expected.arguments.isEmpty) {
        final previous = bindings[expected.name];

        if (previous != null && !TypeRelations.assignable(input, previous, project, AssignabilityPath(), allowDynamicDowncast: false)) {
          if (!TypeRelations.assignable(previous, input, project, AssignabilityPath(), allowDynamicDowncast: false)) {
            return false;
          }
        } else if (previous != null) {
          return true;
        }

        bindings[expected.name] = input;
        return true;
      }

      final resolved = TypeRelations.resolveRelationshipType(input, project);
      final target = TypeRelations.resolveRelationshipType(expected, project);
      if (resolved == null || target == null) {
        return false;
      }
      if (!identical(target.type, expected)) {
        // An alias can expand directly to one of the extension's parameters.
        return infer(resolved.type, target.type, visited);
      }

      final value = resolved.type;
      final reference = resolved.reference;
      final expectedReference = target.reference;
      final declaration = reference?.declaration;
      final same = TypeRelations.sameType(value, expected, reference, expectedReference, project);

      if (same) {
        if (expected.arguments.isEmpty) {
          return true;
        }

        final arguments = value.arguments;
        final instantiated = arguments.isEmpty && declaration != null ? TypeRelations.bindings(value, reference!).values.toList() : arguments;
        return instantiated.length == expected.arguments.length &&
            List.generate(
              instantiated.length,
              (index) => infer(instantiated[index], expected.arguments[index], {...visited}),
            ).every((matches) => matches);
      }

      if (reference != null) {
        // Malformed parents can keep growing their arguments on every step.
        if (!visited.add((reference, expected.comparisonKey))) {
          return false;
        }
        final arguments = TypeRelations.bindings(value, reference);

        for (final parent in TypeRelations.parentTypes(reference, project)) {
          final saved = {...bindings};

          if (infer(parent.substitute(substitutions: arguments), expected, {...visited})) {
            return true;
          }

          bindings
            ..clear()
            ..addAll(saved);
        }
      }

      return !expected.text.split(_RegexPatterns.typeReferenceSeparator).any(names.contains) &&
          TypeRelations.assignable(value, expected, project, AssignabilityPath(), allowDynamicDowncast: false);
    }

    if (formals.isNotEmpty && !infer(receiver, pattern, {})) {
      return null;
    }

    for (final formal in formals) {
      final bound = TypeUse.upperBound(parameter: formal, source: extension, library: library).substitute(substitutions: bindings);
      final value = bindings[formal.name.lexeme] ?? bound;

      if (!TypeRelations.assignable(value, bound, project, AssignabilityPath(), allowDynamicDowncast: false)) {
        return null;
      }

      bindings[formal.name.lexeme] = value;
    }

    final onType = pattern.substitute(substitutions: bindings);
    return TypeRelations.assignable(receiver, onType, project, AssignabilityPath(), allowDynamicDowncast: false)
        ? (match: ExtensionApplicability(extension, onType, project), bindings: bindings)
        : null;
  }

  /// Compares instantiated types while retaining each argument's source scope.
  static bool isAssignableTypeUse(
    TypeUse actual,
    TypeUse expected,
    HeimdallProject project, {
    bool allowDynamicDowncast = true,
  }) {
    if (!expected.isQuery) {
      return TypeRelations.assignable(actual, expected, project, AssignabilityPath(), allowDynamicDowncast: allowDynamicDowncast);
    }
    return queryMatcher(expected, project, allowDynamicDowncast: allowDynamicDowncast)(actual);
  }

  /// Bind the query once in the declaration's scope, even when several
  /// parameters are tested. Each comparison has its own recursion guard.
  @internal
  static bool Function(TypeUse) queryMatcher(TypeUse expected, HeimdallProject project, {required bool allowDynamicDowncast}) {
    final target = TypeRelations.relationshipTarget(expected, project, resolution: TypeResolution.hierarchy);
    return (actual) => TypeRelations.assignable(
      actual,
      target.type,
      project,
      AssignabilityPath(requireResolvedNames: true, unconstrainedArguments: target.unconstrainedArguments),
      expectedLookup: target.lookup,
      matchInherited: target.matchInherited,
      allowDynamicDowncast: allowDynamicDowncast,
    );
  }

  /// Checks instantiated types while carrying substitutions over hierarchy edges.
  static bool isAssignableTo(
    CompilationUnitMember source,
    String actual,
    String expected,
    HeimdallProject project, {
    CompilationUnitMember? actualSource,
  }) {
    return TypeAssignability.isAssignableTypeUse(
      TypeUse.parse(text: actual, source: actualSource ?? source),
      TypeUse.query(text: expected, source: source),
      project,
    );
  }

  /// Checks a runtime declaration against a scoped target or an ancestor
  /// reached through permitted sources.
  static bool isDeclarationAssignableTo(CompilationUnitMember source, String expected, HeimdallProject project) =>
      isModelAssignableTo(project.declarationOf(source), expected, project);

  /// Rule subjects already carry their canonical declaration and binders.
  @internal
  static bool isModelAssignableTo(HeimdallDeclaration model, String expected, HeimdallProject project) {
    final source = model.node;
    if (source is ExtensionDeclaration) {
      return false;
    }

    return TypeAssignability.isAssignableTypeUse(
      source.selfType(project, owner: model),
      TypeUse.query(text: expected, source: source),
      project,
      allowDynamicDowncast: false,
    );
  }

  /// Name patterns use the same initial clauses as exact relationships.
  /// A specific relationship restricts only the subject's initial edge.
  @internal
  static bool hasTypeNameWhere(
    HeimdallDeclaration model,
    HeimdallProject project,
    bool Function(String) test, {
    String? relationship,
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final source = model.node;
    project.unitOf(source);
    if (model.isExtension) {
      return false;
    }

    if (relationship == null && test(model.name)) {
      return true;
    }
    if (relationship == null && project.referenceOptions.allows('dart:core')) {
      if ((source is ClassDeclaration || source is MixinDeclaration || source is EnumDeclaration || source is ClassTypeAlias) && test('Object')) {
        return true;
      }
      if (source is EnumDeclaration) {
        final base = project.languageTypes.enumBase?.name;
        if (base != null && test(base)) {
          return true;
        }
      }
    }

    bool matches(TypeUse type) {
      final text = type.text;
      final shortName = type.name.substring(type.name.lastIndexOf('.') + 1);
      return test(text) || shortName != text && test(shortName);
    }

    if (resolution == TypeResolution.textual) {
      return _anyWrittenParent(model, relationship, fromPackage, (parent) => WrittenType.matchesPattern(parent, model.unit.file.content, test));
    }
    return _anyParent(
      model,
      project,
      relationship: relationship,
      resolution: resolution,
      fromPackage: fromPackage,
      matches: (written, resolved) => matches(written) || !identical(written, resolved.type) && matches(resolved.type),
    );
  }

  /// Checks native members through scoped aliases and allowlisted ancestors.
  /// Native members take precedence over implicit extension members.
  static bool hasInstanceMember(TypeUse type, String name, HeimdallProject project) {
    final visiting = <ReferenceTypeDeclaration>{};
    bool visit(TypeUse type) {
      final reference = TypeRelations.reference(type, project);
      final declaration = reference?.declaration;

      if (declaration == null || !visiting.add(reference!)) {
        return false;
      }

      try {
        final bindings = TypeRelations.bindings(type, reference);

        if (declaration is GenericTypeAlias) {
          return visit(TypeRelations.annotation(declaration.type, reference).substitute(substitutions: bindings));
        }

        if (reference.instanceMemberNames.contains(name)) {
          return true;
        }

        if (reference.memberLookupParentTypes.any(
          (parent) => visit(TypeRelations.annotation(parent, reference).substitute(substitutions: bindings)),
        )) {
          return true;
        }

        if (declaration is ExtensionTypeDeclaration ||
            declaration is ExtensionDeclaration ||
            reference.library?.uri == 'dart:core' && declaration.name == 'Object') {
          return false;
        }

        final references = reference.library?.importer ?? project.referenceLibrariesFor(reference.model?.unit ?? project.unitOf(declaration));
        final core = references.library('dart:core');
        final object = core == null ? null : project.referenceTypes.inLibrary(core, 'Object').singleOrNull;
        return object != null && visit(TypeUse(name: 'Object', source: object.declaration, library: object.library));
      } finally {
        visiting.remove(reference);
      }
    }

    return visit(type);
  }

  /// Follows a declared relationship while preserving type arguments and scopes.
  static bool hasRelationship(
    CompilationUnitMember source,
    String expected,
    HeimdallProject project, {
    required String relationship,
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) => modelHasRelationship(
    project.declarationOf(source),
    expected,
    project,
    relationship: relationship,
    resolution: resolution,
    fromPackage: fromPackage,
  );

  /// Traverses the subject's own written parents without scanning its siblings.
  @internal
  static bool modelHasRelationship(
    HeimdallDeclaration model,
    String expected,
    HeimdallProject project, {
    required String relationship,
    required TypeResolution resolution,
    String? fromPackage,
  }) {
    final source = model.node;
    if (source is ExtensionDeclaration) {
      return false;
    }

    if (resolution == TypeResolution.textual) {
      return _anyWrittenParent(model, relationship, fromPackage, WrittenType(expected).matches);
    }
    final target = TypeRelations.relationshipTarget(
      TypeUse.query(text: expected, source: source),
      project,
      resolution: resolution,
    );
    final resolvedTarget = TypeRelations.resolveRelationshipType(target.type, project, initialLookup: target.lookup);

    if (resolvedTarget == null) {
      return false;
    }

    return _anyParent(
      model,
      project,
      relationship: relationship,
      resolution: resolution,
      fromPackage: fromPackage,
      matches: (_, resolved) {
        final expectedType = target.matchInherited ? TypeRelations.inheritedTarget(resolved.reference, resolvedTarget.type) : resolvedTarget;
        return expectedType != null &&
            TypeRelations.exactResolvedRelationshipType(
              resolved,
              expectedType,
              project,
              wildcardOuterArguments: true,
              unconstrainedArguments: target.unconstrainedArguments,
            );
      },
    );
  }

  static bool _anyWrittenParent(
    HeimdallDeclaration model,
    String? relationship,
    String? fromPackage,
    bool Function(NamedType) matches,
  ) {
    if (fromPackage != null) {
      throw ArgumentError.value(fromPackage, 'fromPackage', 'Textual matching cannot determine a declaring package.');
    }
    final origin = ReferenceTypeDeclaration(declaration: model.node, model: model);
    return TypeRelations.writtenParents(
      origin,
      includeConstraints: false,
      relationship: relationship,
    ).any(matches);
  }

  static bool _anyParent(
    HeimdallDeclaration model,
    HeimdallProject project, {
    required String? relationship,
    required TypeResolution resolution,
    required String? fromPackage,
    required bool Function(TypeUse written, ResolvedTypeUse resolved) matches,
  }) {
    final origin = ReferenceTypeDeclaration(declaration: model.node, model: model);
    final visiting = <ReferenceTypeDeclaration>{origin};
    bool visit(TypeUse type) {
      final resolved = TypeRelations.resolveRelationshipType(type, project);

      if (resolved == null) {
        return false;
      }

      final reference = resolved.reference;
      final declaration = reference?.declaration;

      if (declaration == null || !visiting.add(reference!)) {
        return false;
      }

      try {
        // A facade, alias or intermediate parent can belong to another package.
        // Only the declaration that satisfies the query is constrained.
        if ((fromPackage == null || reference.model?.unit.package.name == fromPackage) && matches(type, resolved)) {
          return true;
        }

        if (resolution != TypeResolution.hierarchy) {
          return false;
        }

        final bindings = TypeRelations.bindings(resolved.type, reference);
        return TypeRelations.parentTypes(
          reference,
          project,
          includeConstraints: relationship == null,
        ).any((parent) => visit(parent.substitute(substitutions: bindings)));
      } finally {
        visiting.remove(reference);
      }
    }

    return TypeRelations.parentTypes(origin, project, relationship: relationship).any(visit);
  }
}
