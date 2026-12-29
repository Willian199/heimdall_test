import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';

/// Predicate-side DSL for member owner declaration rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension MemberDeclaredInClassesThatExtendsMatchingPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes that extend type name matching [pattern].
  MemberPredicateBuilder areDeclaredInClassesThatExtendTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return areDeclaredInClassesThat(classExtendsTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `areDeclaredInClassesThatExtendTypeNameMatching`.
  MemberPredicateBuilder areNotDeclaredInClassesThatExtendTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_memberDoesNotBeDeclaredInClassesThatExtendTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members declared in classes that extend type name matching any value in [patterns].
  MemberPredicateBuilder areDeclaredInClassesThatExtendTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.anyOf(
        valueList.map((value) => classExtendsTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'extend type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Selects members declared in classes that extend type name matching every value in [patterns].
  MemberPredicateBuilder areDeclaredInClassesThatExtendTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        valueList.map((value) => classExtendsTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'extend type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Selects members declared in classes that extend type name matching none of [patterns].
  MemberPredicateBuilder areDeclaredInClassesThatExtendTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        valueList.map((value) => classExtendsTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'extend type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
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
extension MemberDeclaredInClassesThatExtendsMatchingShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes that extend type name matching [pattern].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return beDeclaredInClassesThat(classExtendsTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `beDeclaredInClassesThatExtendTypeNameMatching`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesThatExtendTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return notBeDeclaredInClassesThat(classExtendsTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members to be declared in classes that extend type name matching any value in [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList
            .map((value) => classExtendsTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that extend type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Requires members to be declared in classes that extend type name matching every value in [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        valueList
            .map((value) => classExtendsTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that extend type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Requires members to be declared in classes that extend type name matching none of [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList
            .map((value) => classExtendsTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that extend type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesThatExtendTypeNameMatching(
  RegExp pattern, {
  required TypeResolution resolution,
  required String? fromPackage,
}) {
  final classPredicate = classExtendsTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage);
  return HeimdallPredicate(
    relationshipDescription('not be declared in classes that extend type name matching ${pattern.displayPattern}', resolution, fromPackage),
    (item, project) => !classPredicate.test(item.owner, project),
  );
}
