import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';

/// Predicate-side DSL for member owner declaration rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension MemberDeclaredInClassesThatImplementsStartingWithPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes that implement type name starting with [prefix].
  MemberPredicateBuilder areDeclaredInClassesThatImplementTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return areDeclaredInClassesThat(classImplementsTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `areDeclaredInClassesThatImplementTypeNameStartingWith`.
  MemberPredicateBuilder areNotDeclaredInClassesThatImplementTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_memberDoesNotBeDeclaredInClassesThatImplementTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members declared in classes that implement type name starting with any value in [prefixes].
  MemberPredicateBuilder areDeclaredInClassesThatImplementTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.anyOf(
        valueList.map((value) => classImplementsTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement type name starting with any of ${valueList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects members declared in classes that implement type name starting with every value in [prefixes].
  MemberPredicateBuilder areDeclaredInClassesThatImplementTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        valueList.map((value) => classImplementsTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement type name starting with all of ${valueList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects members declared in classes that implement type name starting with none of [prefixes].
  MemberPredicateBuilder areDeclaredInClassesThatImplementTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        valueList.map((value) => classImplementsTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement type name starting with none of ${valueList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension MemberDeclaredInClassesThatImplementsStartingWithShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes that implement type name starting with [prefix].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return beDeclaredInClassesThat(classImplementsTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `beDeclaredInClassesThatImplementTypeNameStartingWith`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesThatImplementTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return notBeDeclaredInClassesThat(classImplementsTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members to be declared in classes that implement type name starting with any value in [prefixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList
            .map((value) => classImplementsTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that implement type name starting with any of ${valueList.join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Requires members to be declared in classes that implement type name starting with every value in [prefixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.allOf(
        valueList
            .map((value) => classImplementsTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that implement type name starting with all of ${valueList.join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Requires members to be declared in classes that implement type name starting with none of [prefixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList
            .map((value) => classImplementsTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that implement type name starting with none of ${valueList.join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesThatImplementTypeNameStartingWith(
  String prefix, {
  required TypeResolution resolution,
  required String? fromPackage,
}) {
  final classPredicate = classImplementsTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage);
  return HeimdallPredicate(
    relationshipDescription('not be declared in classes that implement type name starting with $prefix', resolution, fromPackage),
    (item, project) => !classPredicate.test(item.owner, project),
  );
}
