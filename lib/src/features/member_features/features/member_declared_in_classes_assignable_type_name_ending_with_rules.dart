import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for member owner declaration rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberDeclaredInClassesAssignableEndingWithPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes assignable to a type whose name ends with [suffix].
  MemberPredicateBuilder areDeclaredInClassesAssignableToTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return areDeclaredInClassesThat(classAssignableToTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `areDeclaredInClassesAssignableToTypeNameEndingWith`.
  MemberPredicateBuilder areNotDeclaredInClassesAssignableToTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_memberDoesNotBeDeclaredInClassesAssignableToTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members declared in classes assignable to a type name ending with any suffix in [suffixes].
  MemberPredicateBuilder areDeclaredInClassesAssignableToTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.anyOf(
        suffixList.map((value) => classAssignableToTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are assignable to type name ending with any of ${suffixList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members declared in classes assignable to type names ending with every suffix in [suffixes].
  MemberPredicateBuilder areDeclaredInClassesAssignableToTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        suffixList.map((value) => classAssignableToTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are assignable to type names ending with all of ${suffixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects members declared in classes assignable to no type name ending with [suffixes].
  MemberPredicateBuilder areDeclaredInClassesAssignableToTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        suffixList.map((value) => classAssignableToTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are assignable to type name ending with none of ${suffixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberDeclaredInClassesAssignableEndingWithShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes assignable to a type whose name ends with [suffix].
  HeimdallRule<HeimdallMember> beDeclaredInClassesAssignableToTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return beDeclaredInClassesThat(classAssignableToTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `beDeclaredInClassesAssignableToTypeNameEndingWith`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesAssignableToTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return notBeDeclaredInClassesThat(classAssignableToTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members to be declared in classes assignable to a type name ending with any suffix in [suffixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesAssignableToTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        suffixList
            .map((value) => classAssignableToTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: 'be declared in classes that are assignable to type name ending with any of ${suffixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires members to be declared in classes assignable to type names ending with every suffix in [suffixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesAssignableToTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        suffixList
            .map((value) => classAssignableToTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: 'be declared in classes that are assignable to type name ending with all of ${suffixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires members to be declared in classes assignable to no type name ending with [suffixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesAssignableToTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        suffixList
            .map((value) => classAssignableToTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: 'be declared in classes that are assignable to type name ending with none of ${suffixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesAssignableToTypeNameEndingWith(
  String suffix, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
}) {
  final classPredicate = classAssignableToTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage);
  return HeimdallPredicate(
    'not be declared in classes assignable to type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => !classPredicate.test(item.owner, project),
  );
}
