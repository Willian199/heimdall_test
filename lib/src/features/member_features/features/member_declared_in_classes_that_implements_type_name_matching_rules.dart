import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';

/// Predicate-side DSL for member owner declaration rules.
extension MemberDeclaredInClassesThatImplementsMatchingPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes that implement type name matching [pattern].
  MemberPredicateBuilder areDeclaredInClassesThatImplementTypeNameMatching(RegExp pattern) {
    return areDeclaredInClassesThat(classImplementsTypeNameMatching(pattern));
  }

  /// Selects members that do not satisfy `areDeclaredInClassesThatImplementTypeNameMatching`.
  MemberPredicateBuilder areNotDeclaredInClassesThatImplementTypeNameMatching(RegExp pattern) {
    return satisfy(_memberDoesNotBeDeclaredInClassesThatImplementTypeNameMatching(pattern));
  }

  /// Selects members declared in classes that implement type name matching any value in [patterns].
  MemberPredicateBuilder areDeclaredInClassesThatImplementTypeNameMatchingAnyOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.anyOf(
        valueList.map(classImplementsTypeNameMatching),
        description: 'implement type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects members declared in classes that implement type name matching every value in [patterns].
  MemberPredicateBuilder areDeclaredInClassesThatImplementTypeNameMatchingAllOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        valueList.map(classImplementsTypeNameMatching),
        description: 'implement type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects members declared in classes that implement type name matching none of [patterns].
  MemberPredicateBuilder areDeclaredInClassesThatImplementTypeNameMatchingNoneOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        valueList.map(classImplementsTypeNameMatching),
        description: 'implement type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
extension MemberDeclaredInClassesThatImplementsMatchingShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes that implement type name matching [pattern].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementTypeNameMatching(RegExp pattern) {
    return beDeclaredInClassesThat(classImplementsTypeNameMatching(pattern));
  }

  /// Requires members not to satisfy `beDeclaredInClassesThatImplementTypeNameMatching`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesThatImplementTypeNameMatching(RegExp pattern) {
    return notBeDeclaredInClassesThat(classImplementsTypeNameMatching(pattern));
  }

  /// Requires members to be declared in classes that implement type name matching any value in [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementTypeNameMatchingAnyOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(classImplementsTypeNameMatching).map(memberShouldBeDeclaredInClassesThat),
        description:
            'be declared in classes that implement type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires members to be declared in classes that implement type name matching every value in [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementTypeNameMatchingAllOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(classImplementsTypeNameMatching).map(memberShouldBeDeclaredInClassesThat),
        description:
            'be declared in classes that implement type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires members to be declared in classes that implement type name matching none of [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementTypeNameMatchingNoneOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(classImplementsTypeNameMatching).map(memberShouldBeDeclaredInClassesThat),
        description:
            'be declared in classes that implement type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesThatImplementTypeNameMatching(RegExp pattern) {
  final classPredicate = classImplementsTypeNameMatching(pattern);
  return HeimdallPredicate(
    'not be declared in classes that implement type name matching ${pattern.displayPattern}',
    (item, project) => !classPredicate.test(item.owner, project),
  );
}
