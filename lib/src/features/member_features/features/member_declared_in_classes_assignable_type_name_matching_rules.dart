import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';

/// Predicate-side DSL for member owner declaration rules.
extension MemberDeclaredInClassesAssignableMatchingPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes that assignable to type name matching [pattern].
  MemberPredicateBuilder areDeclaredInClassesAssignableToTypeNameMatching(RegExp pattern) {
    return areDeclaredInClassesThat(_classAssignableToTypeNameMatching(pattern));
  }

  /// Selects members that do not satisfy `areDeclaredInClassesAssignableToTypeNameMatching`.
  MemberPredicateBuilder areNotDeclaredInClassesAssignableToTypeNameMatching(RegExp pattern) {
    return satisfy(_memberDoesNotBeDeclaredInClassesAssignableToTypeNameMatching(pattern));
  }

  /// Selects members declared in classes that assignable to type name matching any value in [patterns].
  MemberPredicateBuilder areDeclaredInClassesAssignableToTypeNameMatchingAnyOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.anyOf(
        valueList.map(_classAssignableToTypeNameMatching),
        description: 'assignable to type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects members declared in classes that assignable to type name matching every value in [patterns].
  MemberPredicateBuilder areDeclaredInClassesAssignableToTypeNameMatchingAllOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        valueList.map(_classAssignableToTypeNameMatching),
        description: 'assignable to type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects members declared in classes that assignable to type name matching none of [patterns].
  MemberPredicateBuilder areDeclaredInClassesAssignableToTypeNameMatchingNoneOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        valueList.map(_classAssignableToTypeNameMatching),
        description: 'assignable to type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
extension MemberDeclaredInClassesAssignableMatchingShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes that assignable to type name matching [pattern].
  HeimdallRule<HeimdallMember> beDeclaredInClassesAssignableToTypeNameMatching(RegExp pattern) {
    return beDeclaredInClassesThat(_classAssignableToTypeNameMatching(pattern));
  }

  /// Requires members not to satisfy `beDeclaredInClassesAssignableToTypeNameMatching`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesAssignableToTypeNameMatching(RegExp pattern) {
    return notBeDeclaredInClassesThat(_classAssignableToTypeNameMatching(pattern));
  }

  /// Requires members to be declared in classes that assignable to type name matching any value in [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesAssignableToTypeNameMatchingAnyOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(_classAssignableToTypeNameMatching).map(memberShouldBeDeclaredInClassesThat),
        description:
            'be declared in classes that are assignable to type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires members to be declared in classes that assignable to type name matching every value in [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesAssignableToTypeNameMatchingAllOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(_classAssignableToTypeNameMatching).map(memberShouldBeDeclaredInClassesThat),
        description:
            'be declared in classes that are assignable to type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires members to be declared in classes that assignable to type name matching none of [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesAssignableToTypeNameMatchingNoneOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(_classAssignableToTypeNameMatching).map(memberShouldBeDeclaredInClassesThat),
        description:
            'be declared in classes that are assignable to type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classAssignableToTypeNameMatching(RegExp pattern) =>
    classAssignableToTypeNameMatching(pattern, description: 'assignable to type name matching ${pattern.displayPattern}');

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesAssignableToTypeNameMatching(RegExp pattern) {
  final classPredicate = _classAssignableToTypeNameMatching(pattern);
  return HeimdallPredicate(
    'not be declared in classes assignable to type name matching ${pattern.displayPattern}',
    (item, project) => !classPredicate.test(item.owner, project),
  );
}
