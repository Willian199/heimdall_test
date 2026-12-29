import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';

/// Predicate-side DSL for member owner declaration rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension MemberDeclaredInClassesThatImplementsEndingWithPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes that implement a type whose name ends with [suffix].
  MemberPredicateBuilder areDeclaredInClassesThatImplementTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return areDeclaredInClassesThat(classImplementsTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `areDeclaredInClassesThatImplementTypeNameEndingWith`.
  MemberPredicateBuilder areNotDeclaredInClassesThatImplementTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_memberDoesNotBeDeclaredInClassesThatImplementTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members declared in classes that implement a type name ending with any suffix in [suffixes].
  MemberPredicateBuilder areDeclaredInClassesThatImplementTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.anyOf(
        suffixList.map((value) => classImplementsTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement type name ending with any of ${suffixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects members declared in classes that implement type names ending with every suffix in [suffixes].
  MemberPredicateBuilder areDeclaredInClassesThatImplementTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        suffixList.map((value) => classImplementsTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement type names ending with all of ${suffixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects members declared in classes that implement no type name ending with [suffixes].
  MemberPredicateBuilder areDeclaredInClassesThatImplementTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        suffixList.map((value) => classImplementsTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement type name ending with none of ${suffixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension MemberDeclaredInClassesThatImplementsEndingWithShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes that implement a type whose name ends with [suffix].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return beDeclaredInClassesThat(classImplementsTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `beDeclaredInClassesThatImplementTypeNameEndingWith`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesThatImplementTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return notBeDeclaredInClassesThat(classImplementsTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members to be declared in classes that implement a type name ending with any suffix in [suffixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        suffixList
            .map((value) => classImplementsTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that implement type name ending with any of ${suffixList.join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Requires members to be declared in classes that implement type names ending with every suffix in [suffixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        suffixList
            .map((value) => classImplementsTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that implement type name ending with all of ${suffixList.join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Requires members to be declared in classes that implement no type name ending with [suffixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        suffixList
            .map((value) => classImplementsTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that implement type name ending with none of ${suffixList.join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesThatImplementTypeNameEndingWith(
  String suffix, {
  required TypeResolution resolution,
  required String? fromPackage,
}) {
  final classPredicate = classImplementsTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage);
  return HeimdallPredicate(
    relationshipDescription('not be declared in classes that implement type name ending with $suffix', resolution, fromPackage),
    (item, project) => !classPredicate.test(item.owner, project),
  );
}
