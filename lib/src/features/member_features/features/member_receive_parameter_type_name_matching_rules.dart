import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/mapper/model/heimdall_member.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';
import 'package:heimdall_test/src/util/extension/parameters/class_member_extension.dart';
import 'package:heimdall_test/src/util/extension/reg_exp_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for parameter type-name pattern rules.
extension MemberReceiveParameterTypeNameMatchingPredicateRules on MemberPredicateBuilder {
  /// Selects executable members that receive a parameter type name matching [pattern].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder receiveParameterTypeNameMatching(RegExp pattern, {bool strictNullability = false}) {
    return satisfy(_memberParameterTypeNameMatches(pattern, strictNullability: strictNullability));
  }

  /// Selects members that do not satisfy `receiveParameterTypeNameMatching`.
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder notReceiveParameterTypeNameMatching(RegExp pattern, {bool strictNullability = false}) {
    return satisfy(_memberDoesNotReceiveParameterTypeNameMatching(pattern, strictNullability: strictNullability));
  }

  /// Selects executable members that receive a parameter type name matching any pattern in [patterns].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder receiveParameterTypeNameMatchingAnyOf(Iterable<RegExp> patterns, {bool strictNullability = false}) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map((value) => _memberParameterTypeNameMatches(value, strictNullability: strictNullability)),
        description: 'receive any parameter type name matching ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects executable members that receive parameter type names matching every pattern in [patterns].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder receiveParameterTypeNameMatchingAllOf(Iterable<RegExp> patterns, {bool strictNullability = false}) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map((value) => _memberParameterTypeNameMatches(value, strictNullability: strictNullability)),
        description: 'receive all parameter type names matching ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects executable members that receive no parameter type name matching [patterns].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder receiveParameterTypeNameMatchingNoneOf(Iterable<RegExp> patterns, {bool strictNullability = false}) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map((value) => _memberParameterTypeNameMatches(value, strictNullability: strictNullability)),
        description: 'receive no parameter type names matching ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for parameter type-name pattern rules.
extension MemberReceiveParameterTypeNameMatchingShouldRules on MemberShouldBuilder {
  /// Requires executable members to receive a parameter type name matching [pattern].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> receiveParameterTypeNameMatching(RegExp pattern, {bool strictNullability = false}) {
    return satisfy(_memberShouldReceiveParameterTypeNameMatching(pattern, strictNullability: strictNullability));
  }

  /// Requires members not to satisfy `receiveParameterTypeNameMatching`.
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> notReceiveParameterTypeNameMatching(RegExp pattern, {bool strictNullability = false}) {
    return satisfy(_memberShouldNotReceiveParameterTypeNameMatching(pattern, strictNullability: strictNullability));
  }

  /// Requires executable members to receive a parameter type name matching any pattern in [patterns].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> receiveParameterTypeNameMatchingAnyOf(Iterable<RegExp> patterns, {bool strictNullability = false}) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map((value) => _memberShouldReceiveParameterTypeNameMatching(value, strictNullability: strictNullability)),
        description: 'receive any parameter type name matching ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires executable members to receive parameter type names matching every pattern in [patterns].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> receiveParameterTypeNameMatchingAllOf(Iterable<RegExp> patterns, {bool strictNullability = false}) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map((value) => _memberShouldReceiveParameterTypeNameMatching(value, strictNullability: strictNullability)),
        description: 'receive all parameter type names matching ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires executable members to receive no parameter type name matching [patterns].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> receiveParameterTypeNameMatchingNoneOf(Iterable<RegExp> patterns, {bool strictNullability = false}) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map((value) => _memberShouldReceiveParameterTypeNameMatching(value, strictNullability: strictNullability)),
        description: 'receive no parameter type names matching ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberParameterTypeNameMatches(RegExp pattern, {bool strictNullability = false}) {
  return HeimdallPredicate(
    'receive parameter type name matching ${pattern.displayPattern}',
    (item, project) => item.node.receivesResolvedParameterTypeNameWhere(
      project,
      (typeName) => pattern.hasMatch(typeName.forTypeNameComparison(strictNullability: strictNullability)),
    ),
  );
}

HeimdallPredicate<HeimdallMember> _memberDoesNotReceiveParameterTypeNameMatching(RegExp pattern, {bool strictNullability = false}) {
  return HeimdallPredicate(
    'not receive parameter type name matching ${pattern.displayPattern}',
    (item, project) => !item.node.receivesResolvedParameterTypeNameWhere(
      project,
      (typeName) => pattern.hasMatch(typeName.forTypeNameComparison(strictNullability: strictNullability)),
    ),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldReceiveParameterTypeNameMatching(RegExp pattern, {bool strictNullability = false}) {
  return memberCondition(
    'receive parameter type name matching ${pattern.displayPattern}',
    (item, project) => item.node.receivesResolvedParameterTypeNameWhere(
      project,
      (typeName) => pattern.hasMatch(typeName.forTypeNameComparison(strictNullability: strictNullability)),
    ),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldNotReceiveParameterTypeNameMatching(RegExp pattern, {bool strictNullability = false}) {
  return prohibitedMemberCondition(
    'receive parameter type name matching ${pattern.displayPattern}',
    (item, project) => item.node.receivesResolvedParameterTypeNameWhere(
      project,
      (typeName) => pattern.hasMatch(typeName.forTypeNameComparison(strictNullability: strictNullability)),
    ),
  );
}
