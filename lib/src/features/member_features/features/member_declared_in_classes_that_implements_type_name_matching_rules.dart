import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';

/// Predicate-side DSL for member owner declaration rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension MemberDeclaredInClassesThatImplementsMatchingPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes that implement type name matching [pattern].
  MemberPredicateBuilder areDeclaredInClassesThatImplementTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return areDeclaredInClassesThat(classImplementsTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `areDeclaredInClassesThatImplementTypeNameMatching`.
  MemberPredicateBuilder areNotDeclaredInClassesThatImplementTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_memberDoesNotBeDeclaredInClassesThatImplementTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members declared in classes that implement type name matching any value in [patterns].
  MemberPredicateBuilder areDeclaredInClassesThatImplementTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.anyOf(
        valueList.map((value) => classImplementsTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'implement type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Selects members declared in classes that implement type name matching every value in [patterns].
  MemberPredicateBuilder areDeclaredInClassesThatImplementTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        valueList.map((value) => classImplementsTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'implement type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Selects members declared in classes that implement type name matching none of [patterns].
  MemberPredicateBuilder areDeclaredInClassesThatImplementTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        valueList.map((value) => classImplementsTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'implement type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension MemberDeclaredInClassesThatImplementsMatchingShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes that implement type name matching [pattern].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return beDeclaredInClassesThat(classImplementsTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `beDeclaredInClassesThatImplementTypeNameMatching`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesThatImplementTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return notBeDeclaredInClassesThat(classImplementsTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members to be declared in classes that implement type name matching any value in [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList
            .map((value) => classImplementsTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that implement type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Requires members to be declared in classes that implement type name matching every value in [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        valueList
            .map((value) => classImplementsTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that implement type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Requires members to be declared in classes that implement type name matching none of [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList
            .map((value) => classImplementsTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that implement type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesThatImplementTypeNameMatching(
  RegExp pattern, {
  required TypeResolution resolution,
  required String? fromPackage,
}) {
  final classPredicate = classImplementsTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage);
  return HeimdallPredicate(
    relationshipDescription('not be declared in classes that implement type name matching ${pattern.displayPattern}', resolution, fromPackage),
    (item, project) => !classPredicate.test(item.owner, project),
  );
}
