import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/analysis/language_types.dart';
import 'package:heimdall_test/src/util/analysis/structural_type.dart';
import 'package:heimdall_test/src/util/analysis/type_relations.dart';
import 'package:heimdall_test/src/util/extension/static_types/compilation_unit_member_extension.dart';
import 'package:heimdall_test/src/util/extension/type_use_extension.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

/// Stateless entry points; no execution state survives a public query.
final class StaticTypeHierarchy {
  /// Creates queries over the supplied immutable source inputs.
  StaticTypeHierarchy(this.project);

  /// Immutable inputs for this traversal.
  final HeimdallProject project;

  /// Checks nullability without allocating an unrelated common-type traversal.
  bool acceptsNull(TypeUse type) => TypeAssignability.acceptsNull(type, project);

  /// Computes awaited with execution state confined to this operation.
  TypeUse awaited(TypeUse type) => _StaticHierarchyTraversal(project).awaited(type);

  /// One explicit await unwraps one asynchronous result. Further flattening
  /// belongs to the surrounding async return or a subsequent await.
  @internal
  TypeUse awaitOnce(TypeUse type) {
    final resolved = TypeRelations.resolveMemberReceiver(type, project);
    if (resolved?.reference == null) {
      return type;
    }
    final result = futureSupertype(resolved!.type, reference: resolved.reference)?.arguments.singleOrNull;
    if (result == null) {
      return type;
    }
    return result.withNullability(nullable: result.nullable || type.nullable || resolved.type.nullable);
  }

  /// Projects onto the selected declaration and instantiates omitted arguments.
  @internal
  List<TypeUse>? argumentsAs(TypeUse value, SdkClass? contract) {
    if (contract == null) {
      return null;
    }
    for (final parent in _StaticHierarchyTraversal(project).supertypes(value)) {
      if (contract.matches(parent.reference)) {
        return TypeAssignability.bindingsFor(parent.type, parent.reference).values.toList();
      }
    }
    return null;
  }

  /// Projects onto the asynchronous contract, including omitted arguments.
  @internal
  TypeUse? futureSupertype(TypeUse value, {ReferenceTypeDeclaration? reference}) {
    for (final parent in _StaticHierarchyTraversal(project).supertypes(value, reference: reference)) {
      final target = parent.reference;
      if (target.library?.uri != 'dart:async') {
        continue;
      }
      if (TypeRelations.isFutureOr(target) || (project.languageTypes.future?.matches(target) ?? false)) {
        final type = parent.type;
        if (type.arguments.isNotEmpty) {
          return type;
        }
        final arguments = TypeAssignability.bindingsFor(type, target).values.toList();
        return TypeUse(
          name: type.name,
          arguments: arguments,
          nullable: type.nullable,
          source: type.source,
          library: type.library,
          annotation: type.annotation,
        );
      }
    }
    return null;
  }

  /// Computes commonTypeOf with execution state confined to this operation.
  TypeUse? commonTypeOf(Iterable<TypeUse?> types, CompilationUnitMember source, {ReferenceLibrary? library}) =>
      _StaticHierarchyTraversal(project).commonTypeOf(types, source, library: library);

  /// Greatest lower bound for contravariant function inputs.
  @internal
  TypeUse? parameterMeet(TypeUse a, TypeUse b) {
    if (TypeAssignability.isAssignableTypeUse(a, b, project, allowDynamicDowncast: false)) {
      return a;
    }
    if (TypeAssignability.isAssignableTypeUse(b, a, project, allowDynamicDowncast: false)) {
      return b;
    }
    if (acceptsNull(a) && acceptsNull(b)) {
      return a.source.sdkType('Null', project, library: a.library);
    }
    return LanguageTypes.bottom(project, a.source);
  }

  /// Computes commonType with execution state confined to this operation.
  TypeUse? commonType(TypeUse? left, TypeUse? right) => _StaticHierarchyTraversal(project).commonType(left, right);

  /// Yields instantiated supertypes in declaration traversal order.
  Iterable<TypeUse> supertypes(TypeUse type) => _StaticHierarchyTraversal(project).supertypes(type).map((parent) => parent.type);

  /// Tests each declaration while the traversal still has its scoped identity.
  TypeUse? firstSupertypeWhere(TypeUse type, bool Function(ReferenceTypeDeclaration) test, {ReferenceTypeDeclaration? reference}) =>
      _StaticHierarchyTraversal(project).supertypes(type, reference: reference).where((parent) => test(parent.reference)).firstOrNull?.type;
}

/// Nullability, instantiated ancestors and common types within one snapshot.
final class _StaticHierarchyTraversal {
  /// Shares scoped lookup with expression and signature inference.
  _StaticHierarchyTraversal(this.project);

  /// Scoped lookup and type construction for this snapshot.
  final HeimdallProject project;
  final _activeJoins = <(String, String)>{};

  /// Flattens SDK Future/FutureOr ancestors while retaining nullability.
  TypeUse awaited(TypeUse type, [Set<Object>? active]) {
    final origin = TypeRelations.resolveRelationshipType(type, project);
    if (origin == null || origin.reference == null) {
      return origin?.type ?? type;
    }
    final resolved = origin.type;
    final future = StaticTypeHierarchy(project).futureSupertype(resolved, reference: origin.reference);

    if (future == null || future.arguments.length != 1) {
      return resolved;
    }

    // Re-entering a source annotation through a Future implementation can
    // grow the arguments indefinitely. Explicit nesting has distinct sites.
    final syntax = type.annotation;
    final path = active ?? <Object>{};
    if (syntax != null && !identical(resolved, future) && !path.add(type.library?.syntaxIdentity(syntax) ?? syntax)) {
      return resolved;
    }

    final value = awaited(future.arguments.single, path);
    return value.withNullability(nullable: value.nullable || resolved.nullable);
  }

  /// Combines element or return types; an unknown input stays unknown.
  TypeUse? commonTypeOf(Iterable<TypeUse?> types, CompilationUnitMember source, {ReferenceLibrary? library}) {
    final iterator = types.iterator;

    if (!iterator.moveNext()) {
      return TypeUse(name: 'dynamic', source: source, library: library);
    }

    var result = iterator.current;

    if (result == null) {
      return null;
    }

    while (iterator.moveNext()) {
      final type = iterator.current;

      if (type == null) {
        return null;
      }

      result = commonType(result, type);

      if (result == null) {
        return null;
      }
    }

    return result;
  }

  String _joinKey(TypeUse type) {
    final reference = type.referenceIn(project);
    return reference == null ? type.comparisonKey : '${reference.hashCode}<${type.arguments.map(_joinKey).join(',')}>${type.nullable}';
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
      return _joinTypes(left.expandedIn(project), right.expandedIn(project));
    } finally {
      _activeJoins.remove(key);
    }
  }

  TypeUse? _joinTypes(TypeUse left, TypeUse right) {
    if (left.name == 'dynamic' || right.name == 'dynamic') {
      final (value, other) = left.name == 'dynamic' ? (left, right) : (right, left);
      if (value.excludesNull && TypeAssignability.acceptsNull(other, project)) {
        return TypeUse(name: 'dynamic', source: value.source, library: value.library);
      }
      return value;
    }

    final leftReference = left.referenceIn(project);
    final rightReference = right.referenceIn(project);
    if (leftReference == null && TypeRelations.isNever(left, project)) {
      return left.nullable ? right.withNullability(nullable: true) : right;
    }

    if (rightReference == null && TypeRelations.isNever(right, project)) {
      return right.nullable ? left.withNullability(nullable: true) : left;
    }

    bool isNullType(ReferenceTypeDeclaration? reference) =>
        reference != null && reference.library?.uri == 'dart:core' && reference.declaration.name == 'Null';
    if (isNullType(leftReference)) {
      return right.withNullability(nullable: true);
    }

    if (isNullType(rightReference)) {
      return left.withNullability(nullable: true);
    }

    if (left.recordFieldsWith(right) case final fields?) {
      final joined = <(String?, TypeUse)>[];
      for (final (label, a, b) in fields) {
        final type = commonType(a, b);
        if (type == null) {
          return null;
        }
        joined.add((label, type));
      }
      return TypeUse.record(fields: joined, source: left.source, library: left.library).withNullability(nullable: left.nullable || right.nullable);
    }

    if (leftReference != null && left.arguments.length == right.arguments.length && leftReference == rightReference) {
      final arguments = <TypeUse>[];
      for (var index = 0; index < left.arguments.length; index++) {
        final argument = commonType(left.arguments[index], right.arguments[index]);
        if (argument == null) {
          return null;
        }
        arguments.add(argument);
      }

      return TypeUse(
        name: left.name,
        arguments: arguments,
        nullable: left.nullable || right.nullable,
        source: left.source,
        excludesNull: left.excludesNull && right.excludesNull,
        library: left.library,
      );
    }

    if (TypeAssignability.isAssignableTypeUse(left, right, project, allowDynamicDowncast: false)) {
      return right.withNullability(nullable: left.nullable || right.nullable);
    }

    if (TypeAssignability.isAssignableTypeUse(right, left, project, allowDynamicDowncast: false)) {
      return left.withNullability(nullable: left.nullable || right.nullable);
    }

    if (left.function != null && right.function != null) {
      final result = _joinFunctions(left, right) ?? project.languageTypes.function?.instantiate();
      return result?.withNullability(nullable: left.nullable || right.nullable);
    }

    if (left.numericTypeName(project) != null && right.numericTypeName(project) != null) {
      return left.source.sdkType('num', project, library: left.library).withNullability(nullable: left.nullable || right.nullable);
    }

    final common = _commonSupertype(left, right) ?? left.source.sdkType('Object', project, library: left.library);
    return common.withNullability(
      nullable:
          left.nullable ||
          right.nullable ||
          left.lexicalParameter != null && TypeAssignability.acceptsNull(left, project) ||
          right.lexicalParameter != null && TypeAssignability.acceptsNull(right, project),
    );
  }

  TypeUse? _joinFunctions(TypeUse left, TypeUse right) {
    final a = left.function!;
    final other = _alignBinders(left, right.function!);
    if (other == null) {
      return null;
    }
    final inputs = _sharedInputs(a, other);
    final returns = commonType(a.returnType, other.returnType);
    if (inputs == null || returns == null) {
      return null;
    }
    final signature = FunctionTypeUse(returns, inputs, a.binders);
    return TypeUse(name: signature.text, function: signature, source: left.source, library: left.library);
  }

  FunctionTypeUse? _alignBinders(TypeUse left, FunctionTypeUse b) {
    final a = left.function!;
    if (a.binders.length != b.binders.length) {
      return null;
    }
    final substitutions = <String, TypeUse>{};
    for (final (index, binder) in a.binders.indexed) {
      final declaration = binder.declaration;
      if (declaration == null) {
        return null;
      }
      substitutions[b.binders[index].name] = TypeUse.forParameter(parameter: declaration, source: left.source, library: left.library);
    }
    final other = substitutions.isEmpty ? b : b.map((type) => type.substitute(substitutions: substitutions));
    for (final (index, binder) in a.binders.indexed) {
      if (binder.bound?.comparisonKey != other.binders[index].bound?.comparisonKey) {
        return null;
      }
    }

    return other;
  }

  // Only calls accepted by both branches are safe.
  List<FunctionInput>? _sharedInputs(FunctionTypeUse a, FunctionTypeUse other) {
    final inputs = <FunctionInput>[];
    final hierarchy = StaticTypeHierarchy(project);
    for (final (index, input) in a.inputs.indexed) {
      final match = other.inputAt(index, input.name);
      if (match == null) {
        if (input.required) {
          return null;
        }
        continue;
      }
      final type = hierarchy.parameterMeet(input.type, match.type);
      if (type == null) {
        return null;
      }
      inputs.add((name: input.name, type: type, required: input.required || match.required));
    }
    for (final (index, input) in other.inputs.indexed) {
      if (input.required && a.inputAt(index, input.name) == null) {
        return null;
      }
    }
    return inputs;
  }

  TypeUse? _commonSupertype(TypeUse left, TypeUse right) {
    final rightParents = supertypes(right).toList();
    final common = <TypeUse>[];

    for (final parent in supertypes(left)) {
      for (final other in rightParents) {
        if (other.reference == parent.reference) {
          // Distinct nominal types need a shared instantiated supertype.
          // Synthesizing Comparable<UP(A, B)> from Comparable<A> and
          // Comparable<B> both invents types and recurses on F-bounds.
          if (TypeAssignability.isAssignableTypeUse(parent.type, other.type, project, allowDynamicDowncast: false) &&
              TypeAssignability.isAssignableTypeUse(other.type, parent.type, project, allowDynamicDowncast: false)) {
            common.add(parent.type);
          }
        }
      }
    }

    return common
        .where((candidate) => common.every((other) => TypeAssignability.isAssignableTypeUse(candidate, other, project, allowDynamicDowncast: false)))
        .firstOrNull;
  }

  /// Traverses each parent branch with only an active recursion stack.
  Iterable<({TypeUse type, ReferenceTypeDeclaration reference})> supertypes(
    TypeUse type, {
    ReferenceTypeDeclaration? reference,
    Set<ReferenceTypeDeclaration>? visiting,
  }) sync* {
    final resolved = TypeRelations.resolveRelationshipType(type, project, initialLookup: reference == null ? null : (reference: reference));
    final target = resolved?.reference;
    final active = visiting ?? <ReferenceTypeDeclaration>{};

    if (target == null || !active.add(target)) {
      return;
    }

    try {
      yield (type: resolved!.type, reference: target);
      final bindings = TypeAssignability.bindingsFor(resolved.type, target);

      for (final parent in TypeRelations.parentTypes(target, project)) {
        yield* supertypes(parent.substitute(substitutions: bindings), visiting: active);
      }
    } finally {
      active.remove(target);
    }
  }
}
