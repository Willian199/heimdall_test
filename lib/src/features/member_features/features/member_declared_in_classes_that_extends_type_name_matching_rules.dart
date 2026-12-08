import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/util/extension/relationships/compilation_unit_member_extension.dart';

/// Predicate-side DSL for member owner declaration rules.
extension MemberDeclaredInClassesThatExtendsMatchingPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes that extend type name matching [pattern].
  MemberPredicateBuilder areDeclaredInClassesThatExtendTypeNameMatching(RegExp pattern) {
    return areDeclaredInClassesThat(_classExtendsTypeNameMatching(pattern));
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
        valueList.map(_classExtendsTypeNameMatching),
        description: 'extend type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects members declared in classes that extend type name matching every value in [patterns].
  MemberPredicateBuilder areDeclaredInClassesThatExtendTypeNameMatchingAllOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        valueList.map(_classExtendsTypeNameMatching),
        description: 'extend type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects members declared in classes that extend type name matching none of [patterns].
  MemberPredicateBuilder areDeclaredInClassesThatExtendTypeNameMatchingNoneOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        valueList.map(_classExtendsTypeNameMatching),
        description: 'extend type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
extension MemberDeclaredInClassesThatExtendsMatchingShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes that extend type name matching [pattern].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendTypeNameMatching(RegExp pattern) {
    return beDeclaredInClassesThat(_classExtendsTypeNameMatching(pattern));
  }

  /// Requires members not to satisfy `beDeclaredInClassesThatExtendTypeNameMatching`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesThatExtendTypeNameMatching(RegExp pattern) {
    return satisfy(_memberShouldNotBeDeclaredInClassesThatExtendTypeNameMatching(pattern));
  }

  /// Requires members to be declared in classes that extend type name matching any value in [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendTypeNameMatchingAnyOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(_classExtendsTypeNameMatching).map(memberShouldBeDeclaredInClassesThat),
        description: 'be declared in classes that extend type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires members to be declared in classes that extend type name matching every value in [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendTypeNameMatchingAllOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(_classExtendsTypeNameMatching).map(memberShouldBeDeclaredInClassesThat),
        description: 'extend type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires members to be declared in classes that extend type name matching none of [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendTypeNameMatchingNoneOf(Iterable<RegExp> patterns) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(_classExtendsTypeNameMatching).map(memberShouldBeDeclaredInClassesThat),
        description: 'extend type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classExtendsTypeNameMatching(RegExp pattern) {
  return HeimdallPredicate(
    'extend type name matching ${pattern.displayPattern}',
    (item, project) => item.node.extendsTypeNamedWhere(project, pattern.hasMatch),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldNotBeDeclaredInClassesThatExtendTypeNameMatching(RegExp pattern) {
  final classPredicate = _classExtendsTypeNameMatching(pattern);
  return prohibitedMemberCondition(
    'be declared in classes that ${classPredicate.description}',
    (item, project) => classPredicate.test(project.declarationOf(item.owner), project),
  );
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesThatExtendTypeNameMatching(RegExp pattern) {
  final classPredicate = _classExtendsTypeNameMatching(pattern);
  return HeimdallPredicate(
    'not be declared in classes that extend type name matching ${pattern.displayPattern}',
    (item, project) => !classPredicate.test(project.declarationOf(item.owner), project),
  );
}
