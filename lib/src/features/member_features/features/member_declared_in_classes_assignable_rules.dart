import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for member owner declaration rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberDeclaredInClassesAssignablePredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes assignable to [typeName].
  MemberPredicateBuilder areDeclaredInClassesAssignableTo(
    String typeName, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return areDeclaredInClassesThat(classAssignableTo(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `areDeclaredInClassesAssignableTo`.
  MemberPredicateBuilder areNotDeclaredInClassesAssignableTo(
    String typeName, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_memberDoesNotBeDeclaredInClassesAssignableTo(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members declared in classes assignable to any type in [typeNames].
  MemberPredicateBuilder areDeclaredInClassesAssignableToAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return areDeclaredInClassesThat(
      HeimdallPredicate.anyOf(
        typeList.map((value) => classAssignableTo(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are assignable to any of ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members declared in classes assignable to every type in [typeNames].
  MemberPredicateBuilder areDeclaredInClassesAssignableToAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        typeList.map((value) => classAssignableTo(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are assignable to all of ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members declared in classes assignable to none of [typeNames].
  MemberPredicateBuilder areDeclaredInClassesAssignableToNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        typeList.map((value) => classAssignableTo(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are assignable to none of ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberDeclaredInClassesAssignableShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes assignable to [typeName].
  HeimdallRule<HeimdallMember> beDeclaredInClassesAssignableTo(
    String typeName, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return beDeclaredInClassesThat(classAssignableTo(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `beDeclaredInClassesAssignableTo`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesAssignableTo(
    String typeName, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return notBeDeclaredInClassesThat(classAssignableTo(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members to be declared in classes assignable to any type in [typeNames].
  HeimdallRule<HeimdallMember> beDeclaredInClassesAssignableToAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        typeList.map((value) => classAssignableTo(value, resolution: resolution, fromPackage: fromPackage)).map(memberShouldBeDeclaredInClassesThat),
        description: 'be declared in classes that are assignable to any of ${typeList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires members to be declared in classes assignable to every type in [typeNames].
  HeimdallRule<HeimdallMember> beDeclaredInClassesAssignableToAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        typeList.map((value) => classAssignableTo(value, resolution: resolution, fromPackage: fromPackage)).map(memberShouldBeDeclaredInClassesThat),
        description: 'be declared in classes that are assignable to all of ${typeList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires members to be declared in classes assignable to none of [typeNames].
  HeimdallRule<HeimdallMember> beDeclaredInClassesAssignableToNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        typeList.map((value) => classAssignableTo(value, resolution: resolution, fromPackage: fromPackage)).map(memberShouldBeDeclaredInClassesThat),
        description: 'be declared in classes that are assignable to none of ${typeList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesAssignableTo(
  String typeName, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
}) {
  final classPredicate = classAssignableTo(typeName, resolution: resolution, fromPackage: fromPackage);
  return HeimdallPredicate(
    'not be declared in classes assignable to $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => !classPredicate.test(item.owner, project),
  );
}
