import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/mapper/model/heimdall_member.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';
import 'package:heimdall_test/src/util/extension/parameters/class_member_extension.dart';

/// Predicate-side DSL for parameter type-name suffix rules.
extension MemberReceiveParameterTypeNameEndingWithPredicateRules on MemberPredicateBuilder {
  /// Selects executable members that receive a parameter type name ending with [suffix].
  MemberPredicateBuilder receiveParameterTypeNameEndingWith(String suffix) {
    return satisfy(_memberParameterTypeNameEndsWith(suffix));
  }

  /// Selects members that do not satisfy `receiveParameterTypeNameEndingWith`.
  MemberPredicateBuilder notReceiveParameterTypeNameEndingWith(String suffix) {
    return satisfy(_memberDoesNotReceiveParameterTypeNameEndingWith(suffix));
  }

  /// Selects executable members that receive a parameter type name ending with any value in [suffixes].
  MemberPredicateBuilder receiveParameterTypeNameEndingWithAnyOf(Iterable<String> suffixes) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map(_memberParameterTypeNameEndsWith),
        description: 'receive any parameter type name ending with ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects executable members that receive parameter type names ending with every value in [suffixes].
  MemberPredicateBuilder receiveParameterTypeNameEndingWithAllOf(Iterable<String> suffixes) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map(_memberParameterTypeNameEndsWith),
        description: 'receive all parameter type names ending with ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects executable members that receive no parameter type name ending with values in [suffixes].
  MemberPredicateBuilder receiveParameterTypeNameEndingWithNoneOf(Iterable<String> suffixes) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map(_memberParameterTypeNameEndsWith),
        description: 'receive no parameter type names ending with ${valueList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for parameter type-name suffix rules.
extension MemberReceiveParameterTypeNameEndingWithShouldRules on MemberShouldBuilder {
  /// Requires executable members to receive a parameter type name ending with [suffix].
  HeimdallRule<HeimdallMember> receiveParameterTypeNameEndingWith(String suffix) {
    return satisfy(_memberShouldReceiveParameterTypeNameEndingWith(suffix));
  }

  /// Requires members not to satisfy `receiveParameterTypeNameEndingWith`.
  HeimdallRule<HeimdallMember> notReceiveParameterTypeNameEndingWith(String suffix) {
    return satisfy(_memberShouldNotReceiveParameterTypeNameEndingWith(suffix));
  }

  /// Requires executable members to receive a parameter type name ending with any value in [suffixes].
  HeimdallRule<HeimdallMember> receiveParameterTypeNameEndingWithAnyOf(Iterable<String> suffixes) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(_memberShouldReceiveParameterTypeNameEndingWith),
        description: 'receive any parameter type name ending with ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires executable members to receive parameter type names ending with every value in [suffixes].
  HeimdallRule<HeimdallMember> receiveParameterTypeNameEndingWithAllOf(Iterable<String> suffixes) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(_memberShouldReceiveParameterTypeNameEndingWith),
        description: 'receive all parameter type names ending with ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires executable members to receive no parameter type name ending with values in [suffixes].
  HeimdallRule<HeimdallMember> receiveParameterTypeNameEndingWithNoneOf(Iterable<String> suffixes) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(_memberShouldReceiveParameterTypeNameEndingWith),
        description: 'receive no parameter type names ending with ${valueList.join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberParameterTypeNameEndsWith(String suffix) {
  return HeimdallPredicate(
    'receive parameter type name ending with $suffix',
    (item, project) => item.node.receivesResolvedParameterTypeNameWhere(project, (typeName) => typeName.endsWith(suffix)),
  );
}

HeimdallPredicate<HeimdallMember> _memberDoesNotReceiveParameterTypeNameEndingWith(String suffix) {
  return HeimdallPredicate(
    'not receive parameter type name ending with $suffix',
    (item, project) => !item.node.receivesResolvedParameterTypeNameWhere(project, (typeName) => typeName.endsWith(suffix)),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldReceiveParameterTypeNameEndingWith(String suffix) {
  return memberCondition(
    'receive parameter type name ending with $suffix',
    (item, project) => item.node.receivesResolvedParameterTypeNameWhere(project, (typeName) => typeName.endsWith(suffix)),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldNotReceiveParameterTypeNameEndingWith(String suffix) {
  return prohibitedMemberCondition(
    'receive parameter type name ending with $suffix',
    (item, project) => item.node.receivesResolvedParameterTypeNameWhere(project, (typeName) => typeName.endsWith(suffix)),
  );
}
