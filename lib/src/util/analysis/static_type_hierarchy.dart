import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/static_types/compilation_unit_member_extension.dart';
import 'package:heimdall_test/src/util/extension/type_use_extension.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

/// Nullability, instantiated ancestors and common types within one snapshot.
@internal
final class StaticTypeHierarchy {
  /// Shares scoped lookup with expression and signature inference.
  StaticTypeHierarchy(this.project);

  /// Scoped lookup and type construction for this snapshot.
  final HeimdallProject project;
  final _activeJoins = <(String, String)>{};

  /// Whether a known type includes null, following bounds and aliases.
  bool acceptsNull(TypeUse type) => _acceptsNull(type, {});

  bool _acceptsNull(TypeUse type, Set<AstNode> visiting) {
    if (type.nullable || const {'dynamic', 'void', 'Null'}.contains(type.name)) {
      return true;
    }
    final parameter = type.parameter ?? (type.annotation is NamedType ? project.typeSyntax.parameterOf(type.annotation! as NamedType) : null);
    if (parameter != null) {
      return visiting.add(parameter) &&
          (parameter.bound == null || _acceptsNull(TypeUse.fromAnnotation(parameter.bound, type.source, library: type.library), visiting));
    }
    final target = type.referenceIn(project);
    if (target == null || !visiting.add(target.declaration)) {
      return false;
    }
    if (target.declaration is GenericTypeAlias) {
      return _acceptsNull(type.expandedIn(project), visiting);
    }
    if (type.isSdkType(project, 'FutureOr', libraryUri: 'dart:async') && type.arguments.length == 1) {
      return _acceptsNull(type.arguments.single, visiting);
    }
    return false;
  }

  /// Flattens SDK Future/FutureOr ancestors while retaining nullability.
  TypeUse awaited(TypeUse type) {
    final resolved = type.expandedIn(project);
    final future = supertypes(resolved)
        .where(
          (candidate) =>
              candidate.isSdkType(project, 'Future', libraryUri: 'dart:async') || candidate.isSdkType(project, 'FutureOr', libraryUri: 'dart:async'),
        )
        .firstOrNull;
    if (future == null || future.arguments.length != 1) {
      return resolved;
    }
    final value = awaited(future.arguments.single);
    return value.withNullability(value.nullable || resolved.nullable);
  }

  /// Combines element or return types; an unknown input stays unknown.
  TypeUse? commonTypeOf(Iterable<TypeUse?> types, CompilationUnitMember source, {ReferenceLibrary? library}) {
    final values = types.toList();
    if (values.any((type) => type == null)) {
      return null;
    }
    if (values.isEmpty) {
      return TypeUse('dynamic', const [], false, source, library: library);
    }
    var result = values.first;
    for (final type in values.skip(1)) {
      result = commonType(result, type);
      if (result == null) {
        return null;
      }
    }
    return result;
  }

  String _joinKey(TypeUse type) {
    final declaration = type.referenceIn(project)?.declaration;
    return declaration == null ? type.comparisonKey : '${identityHashCode(declaration)}<${type.arguments.map(_joinKey).join(',')}>${type.nullable}';
  }

  /// Computes a common static type with protection against recursive bounds.
  TypeUse? commonType(TypeUse? left, TypeUse? right) {
    if (left == null || right == null) {
      return null;
    }
    final leftKey = _joinKey(left);
    final rightKey = _joinKey(right);
    final key = leftKey.compareTo(rightKey) <= 0 ? (leftKey, rightKey) : (rightKey, leftKey);
    // Recursive nominal supertypes such as Comparable<Self> cannot be joined
    // by repeatedly joining Self. Exclude that candidate instead of recursing.
    if (!_activeJoins.add(key)) {
      return null;
    }
    try {
      return _joinTypes(left, right);
    } finally {
      _activeJoins.remove(key);
    }
  }

  TypeUse? _joinTypes(TypeUse left, TypeUse right) {
    if (left.name == 'dynamic') {
      return left;
    }
    if (right.name == 'dynamic') {
      return right;
    }
    if (left.isSdkType(project, 'Never')) {
      return right;
    }
    if (right.isSdkType(project, 'Never')) {
      return left;
    }
    if (left.isSdkType(project, 'Null')) {
      return right.withNullability(true);
    }
    if (right.isSdkType(project, 'Null')) {
      return left.withNullability(true);
    }
    final leftReference = left.referenceIn(project);
    if (leftReference != null &&
        left.arguments.length == right.arguments.length &&
        leftReference.declaration == right.referenceIn(project)?.declaration) {
      final arguments = [for (var index = 0; index < left.arguments.length; index++) commonType(left.arguments[index], right.arguments[index])];
      if (arguments.any((argument) => argument == null)) {
        return null;
      }
      return TypeUse(
        left.name,
        arguments.cast<TypeUse>(),
        left.nullable || right.nullable,
        left.source,
        library: left.library,
      );
    }
    if (TypeAssignability.isAssignableTypeUse(left, right, project, allowDynamicDowncast: false)) {
      return right.withNullability(left.nullable || right.nullable);
    }
    if (TypeAssignability.isAssignableTypeUse(right, left, project, allowDynamicDowncast: false)) {
      return left.withNullability(left.nullable || right.nullable);
    }
    if (left.numericTypeName(project) != null && right.numericTypeName(project) != null) {
      return left.source.sdkType('num', project, library: left.library);
    }
    final common = _commonSupertype(left, right) ?? left.source.sdkType('Object', project, library: left.library);
    return common.withNullability(left.nullable || right.nullable);
  }

  TypeUse? _commonSupertype(TypeUse left, TypeUse right) {
    final rightParents = supertypes(right).toList();
    final common = <TypeUse>[];
    for (final parent in supertypes(left)) {
      final declaration = parent.referenceIn(project)?.declaration;
      if (declaration == null) {
        continue;
      }
      for (final other in rightParents) {
        if (other.referenceIn(project)?.declaration == declaration) {
          // Distinct nominal types need a shared instantiated supertype.
          // Synthesizing Comparable<UP(A, B)> from Comparable<A> and
          // Comparable<B> both invents types and recurses on F-bounds.
          if (TypeAssignability.isAssignableTypeUse(parent, other, project, allowDynamicDowncast: false) &&
              TypeAssignability.isAssignableTypeUse(other, parent, project, allowDynamicDowncast: false)) {
            common.add(parent);
          }
        }
      }
    }
    return common
        .where((candidate) => common.every((other) => TypeAssignability.isAssignableTypeUse(candidate, other, project, allowDynamicDowncast: false)))
        .firstOrNull;
  }

  /// Visits instantiated ancestors once per declaration and argument list.
  Iterable<TypeUse> supertypes(TypeUse type, [Set<CompilationUnitMember>? visiting, Set<String>? visited]) sync* {
    final resolved = type.expandedIn(project);
    final target = resolved.referenceIn(project);
    final active = visiting ?? <CompilationUnitMember>{};
    if (target == null || active.contains(target.declaration)) {
      return;
    }
    final seen = visited ?? <String>{};
    final key =
        '${identityHashCode(target.declaration)}<${resolved.arguments.map((argument) => argument.comparisonKey).join(',')}>${resolved.nullable}';
    if (!seen.add(key)) {
      return;
    }
    active.add(target.declaration);
    try {
      yield resolved;
      final bindings = TypeAssignability.bindingsFor(resolved, target);
      for (final parent in project.typeSyntax.parentsOf(target.declaration)) {
        yield* supertypes(TypeUse.fromAnnotation(parent, target.declaration, library: target.library).substitute(bindings), active, seen);
      }
    } finally {
      active.remove(target.declaration);
    }
  }
}
