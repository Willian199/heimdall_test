import 'package:heimdall_test/src/core.dart';
import 'package:heimdall_test/src/util/analysis/assignability_path.dart';
import 'package:heimdall_test/src/util/analysis/hierarchy_traversal.dart';
import 'package:heimdall_test/src/util/analysis/structural_type.dart';
import 'package:heimdall_test/src/util/enum/type_query_nullability.dart';
import 'package:heimdall_test/src/util/extension/lookup/compilation_unit_member_extension.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

/// The result of a single scoped lookup, passed directly to its consumer.
@internal
typedef ResolvedTypeUse = ({TypeUse type, ReferenceTypeDeclaration? reference});

/// The outer name may bind to a permitted ancestor during this traversal.
@internal
typedef RelationshipTarget = ({
  ResolvedTypeUse resolved,
  Set<TypeParameter> unconstrainedArguments,
  bool matchInherited,
});

/// Resolves aliases, instantiates parents and compares scoped type uses.
@internal
abstract final class TypeRelations {
  /// Recognizes the language union only in its defining library.
  static bool isFutureOr(ReferenceTypeDeclaration? reference) {
    final library = reference?.library;
    return library != null && library.uri == 'dart:async' && (library.registry.project.languageTypes.union?.matches(reference) ?? false);
  }

  // Bare alias parameters are wildcards. Fixed parts retain their source scope.
  static RelationshipTarget? relationshipTarget(
    TypeUse type,
    HeimdallProject project, {
    required TypeResolution resolution,
    required String? fromPackage,
  }) {
    final source = type.source;
    final candidates = TypeRelations._candidates(type, project);
    final reference = candidates.singleOrNull;

    // An unbound public name can still match an ancestor in another library.
    final matchInherited =
        resolution == TypeResolution.hierarchy &&
        candidates.isEmpty &&
        !type.isStructural &&
        !type.name.contains('.') &&
        !type.name.startsWith('_') &&
        type.name != 'dynamic' &&
        type.name != 'void' &&
        !TypeRelations.isNever(type, project) &&
        !project.unitOf(source).libraryValueNames.contains(type.name) &&
        TypeRelations._parameter(type, project) == null;
    var query = type;
    var unconstrained = const <TypeParameter>{};
    if (type.arguments.isEmpty && reference?.declaration is TypeAlias) {
      final formals = reference!.declaredTypeParameters;
      unconstrained = formals.toSet();
      query = TypeUse(
        name: type.name,
        arguments: [for (final formal in formals) TypeUse.forParameter(parameter: formal, source: reference.declaration, library: reference.library)],
        nullable: type.nullable,
        source: source,
        isQuery: type.isQuery,
        nullabilityConstraint: type.nullabilityConstraint,
      );
    }
    final resolved = resolveRelationshipType(query, project, initialLookup: (reference: reference));
    if (resolved == null || !matchInherited && fromPackage != null && resolved.reference?.model?.unit.package.name != fromPackage) {
      return null;
    }
    return (resolved: resolved, unconstrainedArguments: unconstrained, matchInherited: matchInherited);
  }

  // Bind only the outer query to the declaration already resolved at this
  // step. Its arguments retain the namespace and markers of the original query.
  static ResolvedTypeUse? inheritedTarget(ReferenceTypeDeclaration? actual, TypeUse target, {String? fromPackage}) {
    if (actual == null || actual.declaration.name != target.name || fromPackage != null && actual.model?.unit.package.name != fromPackage) {
      return null;
    }
    return (type: target, reference: actual);
  }

  // An 'on' constraint contributes to the mixin's interface, but is not
  // an explicit extends, implements or with relationship.
  static Iterable<NamedType> writtenParents(ReferenceTypeDeclaration reference, {required bool includeConstraints, String? relationship}) sync* {
    for (final parent in reference.declaredParentTypes) {
      final kind = switch (parent.parent) {
        ExtendsClause() || ClassTypeAlias() => 'extends',
        ImplementsClause() => 'implements',
        WithClause() => 'mixins',
        MixinOnClause() when includeConstraints => 'on',
        _ => null,
      };

      if (kind != null && (relationship == null || relationship == kind)) {
        yield parent;
      }
    }
  }

  /// A name or a bare alias with only open positions needs no mixin inference.
  static bool needsMixinArguments(TypeUse target, Set<TypeParameter> unconstrained) =>
      target.isStructural || target.arguments.any((argument) => !_isWildcard(argument, unconstrained));

  static Iterable<TypeUse> parentTypes(
    ReferenceTypeDeclaration origin,
    HeimdallProject project, {
    String? relationship,
    bool includeConstraints = true,
    bool inferMixinArguments = true,
  }) sync* {
    for (final parent in TypeRelations.writtenParents(origin, relationship: relationship, includeConstraints: includeConstraints)) {
      final type = inferMixinArguments ? parentType(parent, origin, project) : annotation(parent, origin);
      if (type != null) {
        yield type;
      }
    }
  }

  // Member lookup has a different parent order but needs the same substitutions.
  static TypeUse? parentType(NamedType parent, ReferenceTypeDeclaration origin, HeimdallProject project) {
    final type = TypeRelations.annotation(parent, origin);
    if (parent.parent is! WithClause || parent.typeArguments != null) {
      return type;
    }
    final target = TypeRelations.reference(type, project);
    if (target?.declaration is! MixinDeclaration || target!.declaredTypeParameters.isEmpty) {
      return type;
    }
    final inferred = MixinTypeInference(project).argumentsFor(parent, origin, target);
    final arguments = inferred.map((argument) => TypeRelations._mixinArgument(argument, {})).toList();
    if (arguments.contains(null)) {
      return null;
    }
    return TypeUse(
      name: type.name,
      arguments: arguments.cast<TypeUse>(),
      nullable: type.nullable,
      source: type.source,
      annotation: parent,
      library: type.library,
    );
  }

  static TypeUse? _mixinArgument(MixinTypeArgument? argument, Set<MixinTypeArgument> active) {
    if (argument == null || !active.add(argument)) {
      return null;
    }

    try {
      final annotation = argument.type;
      final parameter = annotation is NamedType
          ? annotation.lexicalTypeParameter ??
                (annotation.importPrefix == null ? argument.origin.declaration.declaredTypeParameterNamed(annotation.name.lexeme) : null)
          : null;

      if (parameter != null && argument.bindings.containsKey(parameter)) {
        return TypeRelations._mixinArgument(argument.bindings[parameter], active);
      }

      final used = TypeRelations.referencedParameters(annotation, source: argument.origin.declaration).toSet();
      final bindings = <String, TypeUse>{};

      for (final entry in argument.bindings.entries.where((entry) => used.contains(entry.key))) {
        final value = TypeRelations._mixinArgument(entry.value, active);

        if (value == null) {
          return null;
        }

        bindings[entry.key.name.lexeme] = value;
      }

      return TypeRelations.annotation(annotation, argument.origin).substitute(substitutions: bindings);
    } finally {
      active.remove(argument);
    }
  }

  static TypeUse? aliasType(ReferenceTypeDeclaration reference) => switch (reference.declaration) {
    GenericTypeAlias(:final type) => TypeRelations.annotation(type, reference),
    // Legacy typedef parameters bind the alias, not the resulting function.
    // Resolve the parsed signature in the alias's scope before substitution.
    FunctionTypeAlias(:final returnType, :final parameters) => TypeUse.callable(
      returns: TypeRelations.annotation(returnType, reference),
      parameters: parameters,
      source: reference.declaration,
      library: reference.library,
    ),
    _ => null,
  };

  static TypeUse? expandRelationshipAlias(TypeUse type, HeimdallProject project) => TypeRelations.resolveRelationshipType(type, project)?.type;

  /// Look through parameter bounds only for operations on a receiver. A
  /// returned parameter still denotes its binder, not the upper bound.
  static ResolvedTypeUse? resolveMemberReceiver(TypeUse type, HeimdallProject project, {ReferenceTypeDeclaration? reference}) {
    var resolved = resolveRelationshipType(type, project, initialLookup: reference == null ? null : (reference: reference));
    final seen = <TypeParameter>{};
    while (resolved != null && resolved.reference == null) {
      final receiver = resolved.type;
      final parameter = _parameter(receiver, project);
      if (parameter == null || parameter.bound == null) {
        break;
      }
      if (!seen.add(parameter)) {
        return null;
      }
      final bound = TypeUse.fromAnnotation(
        annotation: parameter.bound,
        source: receiver.source,
        library: receiver.library,
      ).substitute(substitutions: receiver.bindings);
      resolved = resolveRelationshipType(bound, project);
    }
    return resolved;
  }

  // Pass the final lookup directly to the comparison/traversal that consumes it.
  // This record belongs to the current call; no resolution results are stored.
  static ResolvedTypeUse? resolveRelationshipType(
    TypeUse type,
    HeimdallProject project, {
    ({ReferenceTypeDeclaration? reference})? initialLookup,
  }) {
    var current = type;
    var suppliedLookup = initialLookup;

    while (true) {
      final reference = suppliedLookup == null ? TypeRelations.reference(current, project) : suppliedLookup.reference;
      suppliedLookup = null;
      final declaration = reference?.declaration;

      if (current.arguments.isNotEmpty) {
        if (reference != null && current.arguments.length != reference.declaredTypeParameters.length ||
            TypeRelations._parameter(current, project) != null ||
            current.name == 'dynamic' ||
            current.name == 'void') {
          return null;
        }
      }

      if (declaration is ExtensionDeclaration) {
        return null;
      }
      if (declaration is! GenericTypeAlias && declaration is! FunctionTypeAlias) {
        return (type: current, reference: reference);
      }

      if (!TypeRelations.acyclicAliasDefinition(reference!, project, {})) {
        return null;
      }

      final definition = TypeRelations.aliasType(reference)!;
      final scoped = current.isQuery ? definition.asQuery() : definition;
      var expanded = scoped.substitute(substitutions: TypeRelations.bindings(current, reference));
      if (current.isQuery) {
        final forwardsParameter = TypeRelations._parameter(definition, project) != null;
        final constraint = current.nullabilityConstraint == TypeQueryNullability.any && forwardsParameter
            ? expanded.nullabilityConstraint
            : current.nullabilityConstraint;
        expanded = expanded.withQueryConstraint(constraint: constraint);
      }
      current = current.excludesNull ? expanded.withoutNull() : expanded.withNullability(nullable: current.nullable || expanded.nullable);
    }
  }

  // Check the alias definition before substituting possibly nested arguments.
  static bool acyclicAliasDefinition(ReferenceTypeDeclaration reference, HeimdallProject project, Set<ReferenceTypeDeclaration> visiting) {
    final declaration = reference.declaration;

    if (declaration is! GenericTypeAlias && declaration is! FunctionTypeAlias) {
      return true;
    }

    if (!visiting.add(reference)) {
      return false;
    }

    bool visit(AstNode node) {
      if (node is NamedType && node.lexicalTypeParameter == null) {
        // Consultation libraries cannot import a project declaration back
        // into their namespace. Only project aliases can close a local cycle.
        // External aliases get their own check when actually expanded.
        final library = reference.library;
        final prefix = node.importPrefix?.name.lexeme;
        final name = node.name.lexeme;
        ReferenceTypeDeclaration? target;
        if (library != null) {
          target = project.referenceTypes.inLibrary(library, name, prefix: prefix).singleOrNull;
        } else if (project.typeAliases.any((alias) => alias.name == name)) {
          final local = declaration.visibleTypeReferenceDeclarations(project, importPrefix: prefix, name: name).singleOrNull;
          if (local is TypeAlias) {
            target = ReferenceTypeDeclaration(declaration: local);
          }
        }

        if (target != null && !TypeRelations.acyclicAliasDefinition(target, project, visiting)) {
          return false;
        }
      }

      return node.childEntities.whereType<AstNode>().every(visit);
    }

    try {
      return switch (declaration) {
        GenericTypeAlias(:final type) => visit(type),
        FunctionTypeAlias(:final returnType, :final parameters) => (returnType == null || visit(returnType)) && visit(parameters),
        _ => false,
      };
    } finally {
      visiting.remove(reference);
    }
  }

  // A bare alias can leave a position open on either side of a function
  // parameter comparison. A nullable marker still needs the subject type.
  static bool _isWildcard(TypeUse type, Set<TypeParameter> unconstrainedArguments) =>
      type.parameter != null &&
      unconstrainedArguments.contains(type.parameter) &&
      (type.nullabilityConstraint == null || type.nullabilityConstraint == TypeQueryNullability.any);

  static bool _exactRelationshipType(
    TypeUse actual,
    TypeUse expected,
    HeimdallProject project, {
    bool wildcardOuterArguments = false,
    Set<TypeParameter> unconstrainedArguments = const {},
  }) {
    if (_isWildcard(actual, unconstrainedArguments) || _isWildcard(expected, unconstrainedArguments)) {
      return true;
    }
    final left = TypeRelations.resolveRelationshipType(actual, project);
    if (left == null) {
      return false;
    }

    final right = TypeRelations.resolveRelationshipType(expected, project);
    if (right == null) {
      return false;
    }

    return TypeRelations.exactResolvedRelationshipType(
      left,
      right,
      project,
      wildcardOuterArguments: wildcardOuterArguments,
      unconstrainedArguments: unconstrainedArguments,
    );
  }

  static bool exactResolvedRelationshipType(
    ResolvedTypeUse actual,
    ResolvedTypeUse expected,
    HeimdallProject project, {
    bool wildcardOuterArguments = false,
    Set<TypeParameter> unconstrainedArguments = const {},
  }) {
    final left = actual.type;
    final right = expected.type;

    if (right.isQuery && !TypeRelations._queryNullabilityMatches(actual, right, project) ||
        left.isQuery && !right.isQuery && !TypeRelations._queryNullabilityMatches(expected, left, project)) {
      return false;
    }

    if (unconstrainedArguments.contains(TypeRelations._parameter(right, project))) {
      return _hasResolvedOuterType(actual, project);
    }

    if (unconstrainedArguments.contains(TypeRelations._parameter(left, project))) {
      return _hasResolvedOuterType(expected, project);
    }

    if (left.isStructural || right.isStructural) {
      return TypeRelations._structuralAssignable(
                left,
                right,
                project,
                AssignabilityPath(unconstrainedArguments: unconstrainedArguments),
                null,
                exact: true,
              ) ==
              true &&
          TypeRelations._structuralAssignable(
                right,
                left,
                project,
                AssignabilityPath(unconstrainedArguments: unconstrainedArguments),
                null,
                exact: true,
              ) ==
              true;
    }

    final reference = actual.reference;
    final target = expected.reference;
    // No textual fallback: hidden, ambiguous and unavailable names cannot prove
    // a relationship, even when their spelling is identical.
    final same = reference != null && target != null
        ? reference == target
        : TypeRelations._sameParameter(left, right, project) ||
              left.name == right.name && (left.name == 'dynamic' || left.name == 'void') ||
              TypeRelations.isNever(left, project) && TypeRelations.isNever(right, project);

    if (!same) {
      return false;
    }

    if (wildcardOuterArguments && right.arguments.isEmpty) {
      return true;
    }
    // Omitted nested arguments are not wildcards or default instantiations.
    final arguments = left.arguments.isEmpty && reference != null && unconstrainedArguments.isNotEmpty
        ? TypeRelations.bindings(left, reference).values.toList()
        : left.arguments;
    if (arguments.length != right.arguments.length) {
      return false;
    }

    for (var index = 0; index < arguments.length; index++) {
      if (!TypeRelations._exactRelationshipType(
        arguments[index],
        right.arguments[index],
        project,
        unconstrainedArguments: unconstrainedArguments,
      )) {
        return false;
      }
    }

    return true;
  }

  static bool _isResolvedType(TypeUse type, HeimdallProject project, [Set<String> local = const {}]) {
    if (type.arguments.isEmpty && local.contains(type.name)) {
      return true;
    }
    final resolved = resolveRelationshipType(type, project);
    return resolved != null && hasResolvedNames(resolved, project, local);
  }

  static bool hasResolvedNames(ResolvedTypeUse use, HeimdallProject project, [Set<String> local = const {}]) {
    final expanded = use.type;
    bool resolved(TypeUse type, [Set<String>? scope]) => _isResolvedType(type, project, scope ?? local);

    if (expanded.recordShape case final shape?) {
      return shape.positional.every(resolved) && shape.named.values.every(resolved);
    }

    if (expanded.function case final signature?) {
      final scope = {...local, for (final binder in signature.binders) binder.name};
      return resolved(signature.returnType, scope) &&
          signature.inputs.every((input) => resolved(input.type, scope)) &&
          signature.binders.every((binder) => binder.bound == null || resolved(binder.bound!, scope));
    }

    return _hasResolvedOuterType(use, project) && expanded.arguments.every(resolved);
  }

  // Parent substitution carries arguments in their original scope. Only
  // resolve them when a comparison reaches that position in the target.
  static bool _hasResolvedOuterType(ResolvedTypeUse use, HeimdallProject project) {
    final type = use.type;
    return use.reference != null ||
        type.isStructural ||
        type.arguments.isEmpty && (type.name == 'dynamic' || type.name == 'void' || _parameter(type, project) != null || isNever(type, project));
  }

  static bool _queryNullabilityMatches(ResolvedTypeUse subject, TypeUse query, HeimdallProject project) => switch (query.nullabilityConstraint) {
    null || TypeQueryNullability.any => true,
    TypeQueryNullability.nullable => TypeRelations.acceptsNull(subject.type, project, {}, lookup: (reference: subject.reference)),
    TypeQueryNullability.nonNullable => !TypeRelations.acceptsNull(subject.type, project, {}, lookup: (reference: subject.reference)),
  };

  static List<ReferenceTypeDeclaration> _candidates(TypeUse type, HeimdallProject project, {bool aliasesOnly = false}) {
    if (type.isStructural || type.name == 'dynamic' || type.name == 'void' || TypeRelations._parameter(type, project) != null) {
      return const [];
    }

    final dot = type.name.indexOf('.');
    final prefix = dot < 0 ? null : type.name.substring(0, dot);
    final name = dot < 0 ? type.name : type.name.substring(dot + 1);
    final library = type.library;
    if (library == null) {
      return project.referenceTypes.visible(type.source, name, prefix: prefix, aliasesOnly: aliasesOnly);
    }
    final candidates = project.referenceTypes.inLibrary(library, name, prefix: prefix);
    return aliasesOnly && candidates.singleOrNull?.declaration is! TypeAlias ? const [] : candidates;
  }

  static ReferenceTypeDeclaration? reference(TypeUse type, HeimdallProject project, {bool aliasesOnly = false}) {
    final candidates = TypeRelations._candidates(type, project, aliasesOnly: aliasesOnly);
    return candidates.length == 1 ? candidates.single : null;
  }

  static TypeParameter? _parameter(TypeUse type, HeimdallProject project) {
    final lexical = type.lexicalParameter;
    if (lexical != null) {
      return lexical;
    }
    final parameter = type.source.declaredTypeParameterNamed(type.name);
    final library = type.library;
    // A synthetic type in a different namespace cannot bind a parameter of
    // the expression's enclosing class. Written SDK parameters still can.
    if (parameter != null && library != null && !library.sourceFiles.contains(project.referenceSources.sourceOf(type.source))) {
      return null;
    }
    return parameter;
  }

  static bool _sameParameter(TypeUse actual, TypeUse expected, HeimdallProject project) {
    final parameter = TypeRelations._parameter(actual, project);
    final expectedParameter = TypeRelations._parameter(expected, project);
    return parameter != null &&
        expectedParameter != null &&
        (identical(parameter, expectedParameter) ||
            actual.library != null && actual.library?.syntaxIdentity(parameter) == expected.library?.syntaxIdentity(expectedParameter));
  }

  static TypeUse annotation(TypeAnnotation? annotation, ReferenceTypeDeclaration reference) =>
      TypeUse.fromAnnotation(annotation: annotation, source: reference.declaration, library: reference.library);

  /// The bottom type has no class declaration in the SDK syntax tree.
  /// A local declaration, a type parameter or a hidden import can shadow it.
  static bool isNever(TypeUse type, HeimdallProject project) {
    if (type.isStructural || type.arguments.isNotEmpty || !project.referenceOptions.allows('dart:core')) {
      return false;
    }
    final pieces = type.name.split('.');
    if (pieces.length > 2 || _parameter(type, project) != null || pieces.last != project.languageTypes.bottomName) {
      return false;
    }
    final prefix = pieces.length == 2 ? pieces.first : null;
    final library = type.library;
    return library == null
        ? project.referenceTypes.isIntrinsicVisible(type.source, pieces.last, 'dart:core', prefix: prefix)
        : project.referenceTypes.isIntrinsicVisibleInLibrary(library, pieces.last, 'dart:core', prefix: prefix);
  }

  static String? _sdkName(TypeUse type, ReferenceTypeDeclaration? reference, HeimdallProject project) {
    if (TypeRelations._parameter(type, project) != null) {
      return null;
    }

    if (reference?.library?.uri.startsWith('dart:') ?? false) {
      return reference!.declaration.name;
    }

    return null;
  }

  static bool sameType(
    TypeUse actual,
    TypeUse expected,
    ReferenceTypeDeclaration? reference,
    ReferenceTypeDeclaration? target,
    HeimdallProject project,
  ) {
    final parameter = TypeRelations._parameter(actual, project);
    final expectedParameter = TypeRelations._parameter(expected, project);

    if (parameter != null || expectedParameter != null) {
      return TypeRelations._sameParameter(actual, expected, project);
    }

    if (reference != null && target != null) {
      return reference == target;
    }

    if (TypeRelations._candidates(actual, project).length > 1 || TypeRelations._candidates(expected, project).length > 1) {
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
      // Internal best-effort inference can compare an unqualified name here.
      // DSL assignability queries require resolved declarations before comparing.
      final scope = project.unitOf(unresolved.source);
      final prefixed = {
        for (final import in scope.libraryDependencies.whereType<ImportDirective>())
          if (import.prefix != null)
            for (final candidate in project.referenceTypes.visible(unresolved.source, unresolved.name, prefix: import.prefix!.name))
              candidate.declaration,
      };
      return prefixed.isEmpty || prefixed.length == 1 && prefixed.single == resolved.declaration;
    }

    final bottom = isNever(actual, project);
    final expectedBottom = isNever(expected, project);
    return bottom || expectedBottom ? bottom && expectedBottom : actual.name == expected.name;
  }

  static Map<String, TypeUse> bindings(TypeUse type, ReferenceTypeDeclaration reference) {
    final formals = reference.declaredTypeParameters;
    // Inherited methods add their own type parameters, even on a class
    // without parameters. Always give callers a fresh, mutable map.
    if (type.arguments.length >= formals.length) {
      return {for (var i = 0; i < formals.length; i++) formals[i].name.lexeme: type.arguments[i]};
    }
    return TypeRelations.instantiateParameters(
      formals,
      {for (var i = 0; i < type.arguments.length; i++) formals[i].name.lexeme: type.arguments[i]},
      reference.declaration,
      library: reference.library,
    );
  }

  static Map<String, TypeUse> instantiateParameters(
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
        return TypeUse.fromAnnotation(annotation: null, source: source, library: library);
      }

      final formal = formals.firstWhere((formal) => formal.name.lexeme == name);
      final bound = TypeUse.fromAnnotation(annotation: formal.bound, source: source, library: library);
      // Evaluate only referenced parameters, including forward and recursive bounds.
      final used = TypeRelations.referencedParameters(formal.bound).toSet();
      final result = bound.substitute(
        substitutions: {
          ...known,
          for (final parameter in formals)
            if (used.contains(parameter)) parameter.name.lexeme: binding(parameter.name.lexeme),
        },
      );
      evaluating.remove(name);
      return bindings[name] = result;
    }

    return {for (final formal in formals) formal.name.lexeme: binding(formal.name.lexeme)};
  }

  static Iterable<TypeParameter> referencedParameters(AstNode? node, {CompilationUnitMember? source}) sync* {
    if (node == null) {
      return;
    }

    if (node is NamedType) {
      final parameter = node.lexicalTypeParameter ?? (node.importPrefix == null ? source?.declaredTypeParameterNamed(node.name.lexeme) : null);

      if (parameter != null) {
        yield parameter;
      }
    }

    for (final child in node.childEntities.whereType<AstNode>()) {
      yield* TypeRelations.referencedParameters(child, source: source);
    }
  }

  static bool assignable(
    TypeUse actualType,
    TypeUse expectedType,
    HeimdallProject project,
    AssignabilityPath visiting, {
    bool allowDynamicDowncast = true,
    ResolvedTypeUse? resolvedExpected,
    bool matchInherited = false,
    String? fromPackage,
    int? remainingParents,
    HierarchyTraversal? traversal,
  }) {
    if (_isWildcard(actualType, visiting.unconstrainedArguments) || _isWildcard(expectedType, visiting.unconstrainedArguments)) {
      return true;
    }
    final expandedExpected = resolvedExpected ?? TypeRelations.resolveRelationshipType(expectedType, project);
    if (expandedExpected == null || !matchInherited && fromPackage != null && expandedExpected.reference?.model?.unit.package.name != fromPackage) {
      return false;
    }
    final expandedActual = TypeRelations.resolveRelationshipType(actualType, project);
    if (expandedActual == null) {
      return false;
    }
    var actual = expandedActual.type;
    var expected = expandedExpected.type;

    // Check the queried position once, before navigating its ancestors. The
    // marker selects nullability; compatibility still compares the same type.
    // Function parameter variance can place the query on the actual side.
    if (expected.isQuery && expected.nullabilityConstraint != null) {
      if (!TypeRelations._queryNullabilityMatches(expandedActual, expected, project)) {
        return false;
      }
      expected = expected
          .withNullability(nullable: expected.nullabilityConstraint != TypeQueryNullability.nonNullable)
          .withQueryConstraint(constraint: null);
    } else if (actual.isQuery && actual.nullabilityConstraint != null) {
      if (!TypeRelations._queryNullabilityMatches(expandedExpected, actual, project)) {
        return false;
      }
      actual = actual.withQueryConstraint(constraint: null).withNullability(nullable: false);
    }

    final reference = expandedActual.reference;
    final target = matchInherited ? TypeRelations.inheritedTarget(reference, expected, fromPackage: fromPackage) : expandedExpected;
    if (visiting.requireResolvedNames &&
        (!_hasResolvedOuterType(expandedActual, project) || target != null && !_hasResolvedOuterType(target, project))) {
      return false;
    }

    if (visiting.unconstrainedArguments.contains(TypeRelations._parameter(expected, project)) ||
        visiting.unconstrainedArguments.contains(TypeRelations._parameter(actual, project))) {
      return true;
    }

    final expectedReference = target?.reference;
    final declaration = reference?.declaration;
    final comparison = (actual.comparisonKey, expected.comparisonKey);

    if (!visiting.comparisons.add(comparison)) {
      return false;
    }

    try {
      final bottom = reference == null && isNever(actual, project);
      final actualSdkName = TypeRelations._sdkName(actual, reference, project);
      final expectedSdkName = TypeRelations._sdkName(expected, expectedReference, project);

      // These shortcuts can succeed without comparing explicit target
      // arguments, so verify the complete target before taking them.
      if ((actual.name == 'dynamic' || bottom || actualSdkName == 'Null') &&
          (target == null || visiting.requireResolvedNames && !hasResolvedNames(target, project))) {
        return false;
      }

      if (expected.name == 'dynamic' || expected.name == 'void') {
        return true;
      }

      if (bottom && !actual.nullable || actualSdkName == 'Null' && actual.excludesNull) {
        return true;
      }

      // The omitted SDK argument instantiates to dynamic. An outer query
      // marker has already checked the subject's nullability above.
      if (TypeRelations.isFutureOr(expectedReference) && expected.arguments.isEmpty) {
        return true;
      }

      // Distributing a union does not reset the permitted hierarchy depth.
      bool branchMatches(TypeUse left, TypeUse right, {bool? downcast}) => assignable(
        left,
        right,
        project,
        visiting,
        allowDynamicDowncast: downcast ?? allowDynamicDowncast,
        remainingParents: remainingParents,
      );

      // A source union is compatible only when both its value and Future
      // branches are compatible. FutureOr<Never> therefore reduces to Future.
      if (TypeRelations.isFutureOr(reference)) {
        final argument = actual.arguments.isEmpty ? TypeRelations.bindings(actual, reference!).values.single : actual.arguments.single;
        // Compare the original arguments before distributing outer nullability
        // over the branches. Only FutureOr<T?> marks the argument nullable.
        if (TypeRelations.isFutureOr(expectedReference) && (actual.isQuery || expected.isQuery)) {
          return branchMatches(argument, expected.arguments.single);
        }
        final value = TypeRelations.expandRelationshipAlias(argument, project);

        if (value == null) {
          return false;
        }

        // Narrow only the value branch. Future<T?> can still complete with null.
        final valueBranch = actual.excludesNull ? value.withoutNull() : value.withNullability(nullable: value.nullable || actual.nullable);
        if (value.name == 'dynamic' || value.name == 'void') {
          return branchMatches(valueBranch, expected);
        }

        final futureBranch = project.languageTypes.future?.instantiate([argument]).withNullability(nullable: actual.nullable);
        if (futureBranch == null) {
          return false;
        }

        return branchMatches(valueBranch, expected) && branchMatches(futureBranch, expected);
      }

      if (TypeRelations.isFutureOr(expectedReference) && expected.arguments.length == 1) {
        final value = expected.arguments.single;
        final acceptsNull = expected.nullable || TypeRelations.acceptsNull(value, project, {});

        if (actual.nullable && !acceptsNull) {
          return false;
        }

        final valueTarget = value.withNullability(nullable: value.nullable || expected.nullable);

        if (branchMatches(actual, valueTarget)) {
          return true;
        }

        final futureBranch = project.languageTypes.future?.instantiate([value]).withNullability(nullable: acceptsNull);
        if (futureBranch == null) {
          return false;
        }
        return branchMatches(actual, futureBranch, downcast: false);
      }

      final acceptsNull = expected.nullable || expectedSdkName == 'Null';
      if ((actual.nullable || actualSdkName == 'Null') && !acceptsNull) {
        return false;
      }

      if ((actualSdkName == 'Null' || bottom && actual.nullable) && acceptsNull) {
        return true;
      }
      // A dynamic value permits checked assignment, but dynamic type arguments
      // do not make Generic<dynamic> a subtype of Generic<String>.
      if (actual.name == 'dynamic' && !allowDynamicDowncast) {
        return expectedSdkName == 'Object' && expected.nullable;
      }

      if (expectedSdkName == 'Object' || actual.name == 'dynamic') {
        if (declaration is ExtensionTypeDeclaration && !expected.nullable) {
          return declaration.implementsClause?.interfaces.any(
                (type) => TypeRelations.assignable(
                  TypeRelations.annotation(type, reference!).substitute(substitutions: TypeRelations.bindings(actual, reference)),
                  expected,
                  project,
                  visiting,
                ),
              ) ??
              false;
        }

        return actual.name != 'void';
      }

      final structural = TypeRelations._structuralAssignable(actual, expected, project, visiting, expectedReference);

      if (structural != null) {
        return structural;
      }

      final sameDeclaration = target != null && TypeRelations.sameType(actual, expected, reference, expectedReference, project);

      if (sameDeclaration) {
        if (expected.arguments.isEmpty) {
          return true;
        }

        final arguments = actual.arguments.isEmpty
            ? (declaration != null ? TypeRelations.bindings(actual, reference!).values.toList() : <TypeUse>[])
            : actual.arguments;
        if (arguments.length != expected.arguments.length) {
          return false;
        }
        for (var i = 0; i < arguments.length; i++) {
          if (!TypeRelations.assignable(arguments[i], expected.arguments[i], project, visiting, allowDynamicDowncast: false)) {
            return false;
          }
        }
        return true;
      }

      if (remainingParents == 0) {
        return false;
      }

      if (declaration == null) {
        final parameter = TypeRelations._parameter(actual, project);

        if (parameter != null) {
          final bound = TypeUse.upperBound(
            parameter: parameter,
            source: actual.source,
            library: actual.library,
          ).substitute(substitutions: actual.bindings);
          return TypeRelations.assignable(
            actual.excludesNull ? bound.withoutNull() : bound.withNullability(nullable: actual.nullable || bound.nullable),
            expected,
            project,
            visiting,
            resolvedExpected: (type: expected, reference: expectedReference),
            matchInherited: matchInherited,
            fromPackage: fromPackage,
            remainingParents: remainingParents == null ? null : remainingParents - 1,
            allowDynamicDowncast: allowDynamicDowncast,
          );
        }

        return false;
      }

      // Declaration identity stops even malformed expanding generic cycles.
      // Remove on return so siblings can revisit with different substitutions.
      final parentFrame = (reference!, comparison.$2);

      if (!visiting.parents.add(parentFrame)) {
        return false;
      }

      try {
        final search = traversal ?? HierarchyTraversal();
        final implicitEnum = declaration is EnumDeclaration && (project.languageTypes.enumBase?.matches(expectedReference) ?? false);
        if (!search.expand(reference, actual)) {
          return implicitEnum;
        }
        final bindings = TypeRelations.bindings(actual, reference);
        // A nominal target without arguments only needs the declared edges.
        for (final parent in TypeRelations.parentTypes(
          reference,
          project,
          inferMixinArguments: needsMixinArguments(expected, visiting.unconstrainedArguments),
        )) {
          if (TypeRelations.assignable(
            parent.substitute(substitutions: bindings),
            expected,
            project,
            visiting,
            traversal: search,
            resolvedExpected: (type: expected, reference: expectedReference),
            matchInherited: matchInherited,
            fromPackage: fromPackage,
            remainingParents: remainingParents == null ? null : remainingParents - 1,
            allowDynamicDowncast: allowDynamicDowncast,
          )) {
            return true;
          }
        }
        return implicitEnum;
      } finally {
        visiting.parents.remove(parentFrame);
      }
    } finally {
      visiting.comparisons.remove(comparison);
    }
  }

  static bool acceptsNull(TypeUse type, HeimdallProject project, Set<Object> visiting, {({ReferenceTypeDeclaration? reference})? lookup}) {
    if (type.excludesNull) {
      return false;
    }

    if (type.nullable || type.name == 'dynamic' || type.name == 'void') {
      return true;
    }

    final parameter = TypeRelations._parameter(type, project);
    if (parameter != null) {
      final identity = type.library?.syntaxIdentity(parameter) ?? parameter;
      if (!visiting.add(identity)) {
        return false;
      }
      try {
        return TypeRelations.acceptsNull(
          TypeUse.upperBound(parameter: parameter, source: type.source, library: type.library).substitute(substitutions: type.bindings),
          project,
          visiting,
        );
      } finally {
        visiting.remove(identity);
      }
    }

    final reference = lookup == null ? TypeRelations.reference(type, project) : lookup.reference;
    final declaration = reference?.declaration;

    if ((declaration is GenericTypeAlias || declaration is FunctionTypeAlias) && visiting.add(reference!)) {
      try {
        final expanded = TypeRelations.expandRelationshipAlias(type, project);
        return expanded != null && TypeRelations.acceptsNull(expanded, project, visiting);
      } finally {
        visiting.remove(reference);
      }
    }

    final sdk = TypeRelations._sdkName(type, reference, project);
    return sdk == 'Null' ||
        TypeRelations.isFutureOr(reference) && (type.arguments.isEmpty || TypeRelations.acceptsNull(type.arguments.single, project, visiting));
  }

  static bool? _structuralAssignable(
    TypeUse actual,
    TypeUse expected,
    HeimdallProject project,
    AssignabilityPath visiting,
    ReferenceTypeDeclaration? expectedReference, {
    bool exact = false,
  }) {
    bool check(TypeUse left, TypeUse right) => exact
        ? _exactRelationshipType(left, right, project, unconstrainedArguments: visiting.unconstrainedArguments)
        : assignable(left, right, project, visiting, allowDynamicDowncast: false);

    if (actual.recordShape case final record?) {
      if (expectedReference != null && (project.languageTypes.record?.matches(expectedReference) ?? false)) {
        return true;
      }
      final target = expected.recordShape;
      if (target == null || record.positional.length != target.positional.length || record.named.length != target.named.length) {
        return false;
      }
      for (final (index, field) in record.positional.indexed) {
        if (!check(field, target.positional[index])) {
          return false;
        }
      }
      return record.named.entries.every((field) => target.named.containsKey(field.key) && check(field.value, target.named[field.key]!));
    }

    final left = actual.function;
    final right = expected.function;
    if (left == null) {
      return expected.isStructural ? false : null;
    }
    if (expectedReference != null && (project.languageTypes.function?.matches(expectedReference) ?? false)) {
      return true;
    }
    if (right == null || left.binders.length != right.binders.length) {
      return false;
    }

    // Alpha-rename both sets of binders to the same declaration. Contravariant
    // parameters can put the written declaration on either side of the query.
    final leftBindings = <String, TypeUse>{...actual.bindings};
    final rightBindings = <String, TypeUse>{...expected.bindings};
    for (final (index, formal) in left.binders.indexed) {
      final other = right.binders[index];
      final declaration = formal.declaration ?? other.declaration;
      final owner = formal.declaration == null ? expected : actual;
      final binding = declaration == null
          ? TypeUse(name: formal.name, source: actual.source, library: actual.library)
          : TypeUse.forParameter(
              parameter: declaration,
              source: owner.source,
              bindings: formal.declaration == null ? rightBindings : leftBindings,
              library: owner.library,
            );
      leftBindings[formal.name] = binding;
      rightBindings[other.name] = binding;
    }
    for (final (index, formal) in left.binders.indexed) {
      final a =
          formal.bound?.substitute(substitutions: leftBindings) ??
          TypeUse(name: 'Object', nullable: true, source: actual.source, library: actual.library);
      final b =
          right.binders[index].bound?.substitute(substitutions: rightBindings) ??
          TypeUse(name: 'Object', nullable: true, source: expected.source, library: expected.library);
      if (!check(a, b) || !exact && !check(b, a)) {
        return false;
      }
    }
    if (!check(left.returnType.substitute(substitutions: leftBindings), right.returnType.substitute(substitutions: rightBindings))) {
      return false;
    }
    return _compatibleInputs(
      left.inputs,
      right.inputs,
      (input, target) => check(target.substitute(substitutions: rightBindings), input.substitute(substitutions: leftBindings)),
    );
  }

  static bool _compatibleInputs(List<FunctionInput> actual, List<FunctionInput> expected, bool Function(TypeUse, TypeUse) check) {
    final positional = actual.where((input) => input.name == null).toList();
    final target = expected.where((input) => input.name == null).toList();
    if (positional.length < target.length) {
      return false;
    }
    for (final (index, input) in positional.indexed) {
      if (input.required && (index >= target.length || !target[index].required) || index < target.length && !check(input.type, target[index].type)) {
        return false;
      }
    }
    final named = {
      for (final input in actual)
        if (input.name != null) input.name: input,
    };
    final requested = {
      for (final input in expected)
        if (input.name != null) input.name: input,
    };
    return named.values.every((input) => !input.required || (requested[input.name]?.required ?? false)) &&
        requested.values.every((input) => named.containsKey(input.name) && check(named[input.name]!.type, input.type));
  }
}
