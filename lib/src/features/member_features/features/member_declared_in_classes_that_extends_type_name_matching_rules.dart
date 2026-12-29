import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';

/// Predicate-side DSL for member owner declaration rules.
extension MemberDeclaredInClassesThatExtendsMatchingPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes that extend type name matching [pattern].
  MemberPredicateBuilder areDeclaredInClassesThatExtendTypeNameMatching(RegExp pattern) {
    return areDeclaredInClassesThat(classExtendsTypeNameMatching(pattern));
  }

  /// Selects members that do not satisfy `areDeclaredInClassesThatExtendTypeNameMatching`.
  MemberPredicateBuilder areNotDeclaredInClassesThatExtendTypeNameMatching(RegExp pattern) {
    return satisfy(_memberDoesNotBeDeclaredInClassesThatExtendTypeNameMatching(pattern));
  }

  /// Selects members declared in classes that extend type name matching any value in [patterns].
  MemberPredicateBuilder areDeclaredInClassesThatExtendTypeNameMatchingAnyOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.anyOf(
        valueList.map(classExtendsTypeNameMatching),
        description: 'extend type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects members declared in classes that extend type name matching every value in [patterns].
  MemberPredicateBuilder areDeclaredInClassesThatExtendTypeNameMatchingAllOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        valueList.map(classExtendsTypeNameMatching),
        description: 'extend type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects members declared in classes that extend type name matching none of [patterns].
  MemberPredicateBuilder areDeclaredInClassesThatExtendTypeNameMatchingNoneOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        valueList.map(classExtendsTypeNameMatching),
        description: 'extend type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
extension MemberDeclaredInClassesThatExtendsMatchingShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes that extend type name matching [pattern].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendTypeNameMatching(RegExp pattern) {
    return beDeclaredInClassesThat(classExtendsTypeNameMatching(pattern));
  }

  /// Requires members not to satisfy `beDeclaredInClassesThatExtendTypeNameMatching`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesThatExtendTypeNameMatching(RegExp pattern) {
    return notBeDeclaredInClassesThat(classExtendsTypeNameMatching(pattern));
  }

  /// Requires members to be declared in classes that extend type name matching any value in [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendTypeNameMatchingAnyOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(classExtendsTypeNameMatching).map(memberShouldBeDeclaredInClassesThat),
        description: 'be declared in classes that extend type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires members to be declared in classes that extend type name matching every value in [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendTypeNameMatchingAllOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(classExtendsTypeNameMatching).map(memberShouldBeDeclaredInClassesThat),
        description: 'be declared in classes that extend type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires members to be declared in classes that extend type name matching none of [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendTypeNameMatchingNoneOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(classExtendsTypeNameMatching).map(memberShouldBeDeclaredInClassesThat),
        description: 'be declared in classes that extend type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesThatExtendTypeNameMatching(RegExp pattern) {
  final classPredicate = classExtendsTypeNameMatching(pattern);
  return HeimdallPredicate(
    'not be declared in classes that extend type name matching ${pattern.displayPattern}',
    (item, project) => !classPredicate.test(item.owner, project),
  );
}
