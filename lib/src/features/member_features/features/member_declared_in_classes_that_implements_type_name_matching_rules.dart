import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/util/extension/relationships/compilation_unit_member_extension.dart';

/// Predicate-side DSL for member owner declaration rules.
extension MemberDeclaredInClassesThatImplementsMatchingPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes that implement type name matching [pattern].
  MemberPredicateBuilder areDeclaredInClassesThatImplementTypeNameMatching(RegExp pattern) {
    return areDeclaredInClassesThat(_classImplementsTypeNameMatching(pattern));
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
        valueList.map(_classImplementsTypeNameMatching),
        description: 'implement type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects members declared in classes that implement type name matching every value in [patterns].
  MemberPredicateBuilder areDeclaredInClassesThatImplementTypeNameMatchingAllOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        valueList.map(_classImplementsTypeNameMatching),
        description: 'implement type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects members declared in classes that implement type name matching none of [patterns].
  MemberPredicateBuilder areDeclaredInClassesThatImplementTypeNameMatchingNoneOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        valueList.map(_classImplementsTypeNameMatching),
        description: 'implement type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
extension MemberDeclaredInClassesThatImplementsMatchingShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes that implement type name matching [pattern].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementTypeNameMatching(RegExp pattern) {
    return beDeclaredInClassesThat(_classImplementsTypeNameMatching(pattern));
  }

  /// Requires members not to satisfy `beDeclaredInClassesThatImplementTypeNameMatching`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesThatImplementTypeNameMatching(RegExp pattern) {
    return satisfy(_memberShouldNotBeDeclaredInClassesThatImplementTypeNameMatching(pattern));
  }

  /// Requires members to be declared in classes that implement type name matching any value in [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementTypeNameMatchingAnyOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(_classImplementsTypeNameMatching).map(memberShouldBeDeclaredInClassesThat),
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
        valueList.map(_classImplementsTypeNameMatching).map(memberShouldBeDeclaredInClassesThat),
        description: 'implement type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires members to be declared in classes that implement type name matching none of [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementTypeNameMatchingNoneOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(_classImplementsTypeNameMatching).map(memberShouldBeDeclaredInClassesThat),
        description: 'implement type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classImplementsTypeNameMatching(RegExp pattern) {
  return HeimdallPredicate(
    'implement type name matching ${pattern.displayPattern}',
    (item, project) => item.node.implementsTypeNamedWhere(project, pattern.hasMatch),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldNotBeDeclaredInClassesThatImplementTypeNameMatching(RegExp pattern) {
  final classPredicate = _classImplementsTypeNameMatching(pattern);
  return prohibitedMemberCondition(
    'be declared in classes that ${classPredicate.description}',
    (item, project) => classPredicate.test(project.declarationOf(item.owner), project),
  );
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesThatImplementTypeNameMatching(RegExp pattern) {
  final classPredicate = _classImplementsTypeNameMatching(pattern);
  return HeimdallPredicate(
    'not be declared in classes that implement type name matching ${pattern.displayPattern}',
    (item, project) => !classPredicate.test(project.declarationOf(item.owner), project),
  );
}
