import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/mapper/model/heimdall_member.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';
import 'package:heimdall_test/src/util/extension/parameters/class_member_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for parameter type-name prefix rules.
extension MemberReceiveParameterTypeNameStartingWithPredicateRules on MemberPredicateBuilder {
  /// Selects executable members that receive a parameter type name starting with [prefix].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder receiveParameterTypeNameStartingWith(String prefix, {bool strictNullability = false}) {
    return satisfy(_memberParameterTypeNameStartsWith(prefix, strictNullability: strictNullability));
  }

  /// Selects members that do not satisfy `receiveParameterTypeNameStartingWith`.
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder notReceiveParameterTypeNameStartingWith(String prefix, {bool strictNullability = false}) {
    return satisfy(_memberDoesNotReceiveParameterTypeNameStartingWith(prefix, strictNullability: strictNullability));
  }

  /// Selects executable members that receive a parameter type name starting with any value in [prefixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder receiveParameterTypeNameStartingWithAnyOf(Iterable<String> prefixes, {bool strictNullability = false}) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map((value) => _memberParameterTypeNameStartsWith(value, strictNullability: strictNullability)),
        description: 'receive any parameter type name starting with ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects executable members that receive parameter type names starting with every value in [prefixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder receiveParameterTypeNameStartingWithAllOf(Iterable<String> prefixes, {bool strictNullability = false}) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map((value) => _memberParameterTypeNameStartsWith(value, strictNullability: strictNullability)),
        description: 'receive all parameter type names starting with ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects executable members that receive no parameter type name starting with values in [prefixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder receiveParameterTypeNameStartingWithNoneOf(Iterable<String> prefixes, {bool strictNullability = false}) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map((value) => _memberParameterTypeNameStartsWith(value, strictNullability: strictNullability)),
        description: 'receive no parameter type names starting with ${valueList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for parameter type-name prefix rules.
extension MemberReceiveParameterTypeNameStartingWithShouldRules on MemberShouldBuilder {
  /// Requires executable members to receive a parameter type name starting with [prefix].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> receiveParameterTypeNameStartingWith(String prefix, {bool strictNullability = false}) {
    return satisfy(_memberShouldReceiveParameterTypeNameStartingWith(prefix, strictNullability: strictNullability));
  }

  /// Requires members not to satisfy `receiveParameterTypeNameStartingWith`.
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> notReceiveParameterTypeNameStartingWith(String prefix, {bool strictNullability = false}) {
    return satisfy(_memberShouldNotReceiveParameterTypeNameStartingWith(prefix, strictNullability: strictNullability));
  }

  /// Requires executable members to receive a parameter type name starting with any value in [prefixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> receiveParameterTypeNameStartingWithAnyOf(Iterable<String> prefixes, {bool strictNullability = false}) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map((value) => _memberShouldReceiveParameterTypeNameStartingWith(value, strictNullability: strictNullability)),
        description: 'receive any parameter type name starting with ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires executable members to receive parameter type names starting with every value in [prefixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> receiveParameterTypeNameStartingWithAllOf(Iterable<String> prefixes, {bool strictNullability = false}) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map((value) => _memberShouldReceiveParameterTypeNameStartingWith(value, strictNullability: strictNullability)),
        description: 'receive all parameter type names starting with ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires executable members to receive no parameter type name starting with values in [prefixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> receiveParameterTypeNameStartingWithNoneOf(Iterable<String> prefixes, {bool strictNullability = false}) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map((value) => _memberShouldReceiveParameterTypeNameStartingWith(value, strictNullability: strictNullability)),
        description: 'receive no parameter type names starting with ${valueList.join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberParameterTypeNameStartsWith(String prefix, {bool strictNullability = false}) {
  return HeimdallPredicate(
    'receive parameter type name starting with $prefix',
    (item, project) => item.node.receivesResolvedParameterTypeNameWhere(
      project,
      (typeName) => typeName
          .forTypeNameComparison(strictNullability: strictNullability)
          .startsWith(prefix.forTypeNameComparison(strictNullability: strictNullability)),
    ),
  );
}

HeimdallPredicate<HeimdallMember> _memberDoesNotReceiveParameterTypeNameStartingWith(String prefix, {bool strictNullability = false}) {
  return HeimdallPredicate(
    'not receive parameter type name starting with $prefix',
    (item, project) => !item.node.receivesResolvedParameterTypeNameWhere(
      project,
      (typeName) => typeName
          .forTypeNameComparison(strictNullability: strictNullability)
          .startsWith(prefix.forTypeNameComparison(strictNullability: strictNullability)),
    ),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldReceiveParameterTypeNameStartingWith(String prefix, {bool strictNullability = false}) {
  return memberCondition(
    'receive parameter type name starting with $prefix',
    (item, project) => item.node.receivesResolvedParameterTypeNameWhere(
      project,
      (typeName) => typeName
          .forTypeNameComparison(strictNullability: strictNullability)
          .startsWith(prefix.forTypeNameComparison(strictNullability: strictNullability)),
    ),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldNotReceiveParameterTypeNameStartingWith(String prefix, {bool strictNullability = false}) {
  return prohibitedMemberCondition(
    'receive parameter type name starting with $prefix',
    (item, project) => item.node.receivesResolvedParameterTypeNameWhere(
      project,
      (typeName) => typeName
          .forTypeNameComparison(strictNullability: strictNullability)
          .startsWith(prefix.forTypeNameComparison(strictNullability: strictNullability)),
    ),
  );
}
