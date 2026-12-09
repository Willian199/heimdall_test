import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/util/extension/relationships/compilation_unit_member_extension.dart';

/// Predicate-side DSL for member owner declaration rules.
extension MemberDeclaredInClassesThatHaveMixinMatchingPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes that mixin type name matching [pattern].
  MemberPredicateBuilder areDeclaredInClassesThatApplyMixinTypeNameMatching(RegExp pattern) {
    return areDeclaredInClassesThat(_classMixesInTypeNameMatching(pattern));
  }

  /// Selects members that do not satisfy `areDeclaredInClassesThatApplyMixinTypeNameMatching`.
  MemberPredicateBuilder areNotDeclaredInClassesThatApplyMixinTypeNameMatching(RegExp pattern) {
    return satisfy(_memberDoesNotBeDeclaredInClassesThatHaveMixinTypeNameMatching(pattern));
  }

  /// Selects members declared in classes that mixin type name matching any value in [patterns].
  MemberPredicateBuilder areDeclaredInClassesThatApplyMixinTypeNameMatchingAnyOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.anyOf(
        valueList.map(_classMixesInTypeNameMatching),
        description: 'mixin type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects members declared in classes that mixin type name matching every value in [patterns].
  MemberPredicateBuilder areDeclaredInClassesThatApplyMixinTypeNameMatchingAllOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        valueList.map(_classMixesInTypeNameMatching),
        description: 'mixin type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects members declared in classes that mixin type name matching none of [patterns].
  MemberPredicateBuilder areDeclaredInClassesThatApplyMixinTypeNameMatchingNoneOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        valueList.map(_classMixesInTypeNameMatching),
        description: 'mixin type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
extension MemberDeclaredInClassesThatHaveMixinMatchingShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes that mixin type name matching [pattern].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatApplyMixinTypeNameMatching(RegExp pattern) {
    return beDeclaredInClassesThat(_classMixesInTypeNameMatching(pattern));
  }

  /// Requires members not to satisfy `beDeclaredInClassesThatApplyMixinTypeNameMatching`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesThatApplyMixinTypeNameMatching(RegExp pattern) {
    return satisfy(_memberShouldNotBeDeclaredInClassesThatHaveMixinTypeNameMatching(pattern));
  }

  /// Requires members to be declared in classes that mixin type name matching any value in [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatApplyMixinTypeNameMatchingAnyOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(_classMixesInTypeNameMatching).map(memberShouldBeDeclaredInClassesThat),
        description:
            'be declared in classes that mix in a type with name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires members to be declared in classes that mixin type name matching every value in [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatApplyMixinTypeNameMatchingAllOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(_classMixesInTypeNameMatching).map(memberShouldBeDeclaredInClassesThat),
        description: 'mixin type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires members to be declared in classes that mixin type name matching none of [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatApplyMixinTypeNameMatchingNoneOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(_classMixesInTypeNameMatching).map(memberShouldBeDeclaredInClassesThat),
        description: 'mixin type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classMixesInTypeNameMatching(RegExp pattern) {
  return HeimdallPredicate(
    'mixin type name matching ${pattern.displayPattern}',
    (item, project) => item.node.mixesInTypeNamedWhere(project, pattern.hasMatch),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldNotBeDeclaredInClassesThatHaveMixinTypeNameMatching(RegExp pattern) {
  final classPredicate = _classMixesInTypeNameMatching(pattern);
  return prohibitedMemberCondition(
    'be declared in classes that ${classPredicate.description}',
    (item, project) => classPredicate.test(project.declarationOf(item.owner), project),
  );
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesThatHaveMixinTypeNameMatching(RegExp pattern) {
  final classPredicate = _classMixesInTypeNameMatching(pattern);
  return HeimdallPredicate(
    'not be declared in classes that have mixin type name matching ${pattern.displayPattern}',
    (item, project) => !classPredicate.test(project.declarationOf(item.owner), project),
  );
}
