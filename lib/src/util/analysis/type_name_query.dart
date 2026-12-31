import 'package:heimdall_test/src/core.dart';
import 'package:heimdall_test/src/util/analysis/hierarchy_traversal.dart';
import 'package:heimdall_test/src/util/analysis/type_relations.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

/// Projects spellings for name-based rules, preserving each type's own scope.
@internal
final class TypeNameQuery {
  const TypeNameQuery(this.project, this.resolution, this.fromPackage, {this.includeTypeArguments = true});

  final HeimdallProject project;
  final TypeResolution resolution;
  final String? fromPackage;

  /// Declaration names do not need the rendered generic signature. Resolution
  /// still uses the arguments for alias expansion and parent substitution.
  final bool includeTypeArguments;

  /// Reject unrelated names before consulting the declaration's namespace.
  ResolvedTypeUse? resolve(TypeUse type, bool Function(String) test) {
    if (resolution == TypeResolution.direct && !type.isStructural && !_qualifiedAndSimple(type).any(test)) {
      return null;
    }
    return TypeRelations.resolveRelationshipType(type, project, resolution: resolution);
  }

  /// An explicitly requested typedef can name a constructor or static method.
  /// Check the member on its target without exposing that target as a match.
  ResolvedTypeUse? callOwner(ResolvedTypeUse? receiver) {
    final reference = receiver?.reference;
    if (reference?.declaration is! GenericTypeAlias) {
      return receiver;
    }
    return TypeRelations.resolveRelationshipType(receiver!.type, project, initialLookup: (reference: reference));
  }

  bool matchesSignature(TypeUse? type, bool Function(String) test) {
    if (type == null) {
      return false;
    }
    final resolved = resolve(type, test);
    return resolved != null && names(type, resolved: resolved).any(test);
  }

  /// Resolve before exposing any spelling. Callers that already resolved the
  /// receiver to validate a call can pass that same result as [resolved].
  Iterable<String> names(TypeUse type, {ResolvedTypeUse? resolved}) sync* {
    final root = resolved ?? TypeRelations.resolveRelationshipType(type, project, resolution: resolution);
    if (root == null) {
      return;
    }
    yield* _spellings(type, root);
    final reference = root.reference;
    if (resolution == TypeResolution.hierarchy && reference != null) {
      yield* _ancestors(root.type, reference, {reference}, HierarchyTraversal());
    }
  }

  Iterable<String> _ancestors(
    TypeUse type,
    ReferenceTypeDeclaration reference,
    Set<ReferenceTypeDeclaration> path,
    HierarchyTraversal traversal,
  ) sync* {
    if (!traversal.expand(reference, type)) {
      return;
    }
    final bindings = TypeRelations.bindings(type, reference);
    for (final parent in TypeRelations.parentTypes(reference, project, inferMixinArguments: includeTypeArguments)) {
      final substituted = parent.substitute(substitutions: bindings);
      final input = type.nullable ? substituted.withNullability(nullable: true) : substituted;
      final resolved = TypeRelations.resolveRelationshipType(input, project);
      final next = resolved?.reference;
      if (resolved == null || next == null || !path.add(next)) {
        continue;
      }
      try {
        yield* _spellings(input, resolved);
        yield* _ancestors(resolved.type, next, path, traversal);
      } finally {
        path.remove(next);
      }
    }
  }

  Iterable<String> _spellings(TypeUse input, ResolvedTypeUse resolved) sync* {
    final reference = resolved.reference;
    if (reference == null) {
      if (fromPackage == null && resolved.type.function != null) {
        yield project.staticTypes.name(resolved.type)!;
      }
      if (fromPackage == null && TypeRelations.hasResolvedNames(resolved, project)) {
        yield resolved.type.text;
      }
      return;
    }
    if (fromPackage != null && reference.model?.unit.package.name != fromPackage) {
      return;
    }
    yield* _qualifiedAndSimple(input);
    if (!identical(input, resolved.type)) {
      yield* _qualifiedAndSimple(resolved.type);
    }
  }

  Iterable<String> _qualifiedAndSimple(TypeUse type) sync* {
    final text = includeTypeArguments ? type.text : type.name;
    yield text;
    final dot = type.name.lastIndexOf('.');
    if (dot >= 0) {
      yield text.substring(dot + 1);
    }
  }
}
