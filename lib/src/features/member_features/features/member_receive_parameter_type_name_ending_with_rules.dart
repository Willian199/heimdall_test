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

/// Predicate-side DSL for parameter type-name suffix rules.
extension MemberReceiveParameterTypeNameEndingWithPredicateRules on MemberPredicateBuilder {
  /// Selects executable members that receive a parameter type name ending with [suffix].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder receiveParameterTypeNameEndingWith(String suffix, {bool strictNullability = false}) {
    return satisfy(_memberParameterTypeNameEndsWith(suffix, strictNullability: strictNullability));
  }

  /// Selects members that do not satisfy `receiveParameterTypeNameEndingWith`.
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder notReceiveParameterTypeNameEndingWith(String suffix, {bool strictNullability = false}) {
    return satisfy(_memberDoesNotReceiveParameterTypeNameEndingWith(suffix, strictNullability: strictNullability));
  }

  /// Selects executable members that receive a parameter type name ending with any value in [suffixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder receiveParameterTypeNameEndingWithAnyOf(Iterable<String> suffixes, {bool strictNullability = false}) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map((value) => _memberParameterTypeNameEndsWith(value, strictNullability: strictNullability)),
        description: 'receive any parameter type name ending with ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects executable members that receive parameter type names ending with every value in [suffixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder receiveParameterTypeNameEndingWithAllOf(Iterable<String> suffixes, {bool strictNullability = false}) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map((value) => _memberParameterTypeNameEndsWith(value, strictNullability: strictNullability)),
        description: 'receive all parameter type names ending with ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects executable members that receive no parameter type name ending with values in [suffixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder receiveParameterTypeNameEndingWithNoneOf(Iterable<String> suffixes, {bool strictNullability = false}) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map((value) => _memberParameterTypeNameEndsWith(value, strictNullability: strictNullability)),
        description: 'receive no parameter type names ending with ${valueList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for parameter type-name suffix rules.
extension MemberReceiveParameterTypeNameEndingWithShouldRules on MemberShouldBuilder {
  /// Requires executable members to receive a parameter type name ending with [suffix].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> receiveParameterTypeNameEndingWith(String suffix, {bool strictNullability = false}) {
    return satisfy(_memberShouldReceiveParameterTypeNameEndingWith(suffix, strictNullability: strictNullability));
  }

  /// Requires members not to satisfy `receiveParameterTypeNameEndingWith`.
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> notReceiveParameterTypeNameEndingWith(String suffix, {bool strictNullability = false}) {
    return satisfy(_memberShouldNotReceiveParameterTypeNameEndingWith(suffix, strictNullability: strictNullability));
  }

  /// Requires executable members to receive a parameter type name ending with any value in [suffixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> receiveParameterTypeNameEndingWithAnyOf(Iterable<String> suffixes, {bool strictNullability = false}) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map((value) => _memberShouldReceiveParameterTypeNameEndingWith(value, strictNullability: strictNullability)),
        description: 'receive any parameter type name ending with ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires executable members to receive parameter type names ending with every value in [suffixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> receiveParameterTypeNameEndingWithAllOf(Iterable<String> suffixes, {bool strictNullability = false}) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map((value) => _memberShouldReceiveParameterTypeNameEndingWith(value, strictNullability: strictNullability)),
        description: 'receive all parameter type names ending with ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires executable members to receive no parameter type name ending with values in [suffixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> receiveParameterTypeNameEndingWithNoneOf(Iterable<String> suffixes, {bool strictNullability = false}) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map((value) => _memberShouldReceiveParameterTypeNameEndingWith(value, strictNullability: strictNullability)),
        description: 'receive no parameter type names ending with ${valueList.join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberParameterTypeNameEndsWith(String suffix, {bool strictNullability = false}) {
  return HeimdallPredicate(
    'receive parameter type name ending with $suffix',
    (item, project) => item.node.receivesResolvedParameterTypeNameWhere(
      project,
      (typeName) => typeName
          .forTypeNameComparison(strictNullability: strictNullability)
          .endsWith(suffix.forTypeNameComparison(strictNullability: strictNullability)),
    ),
  );
}

HeimdallPredicate<HeimdallMember> _memberDoesNotReceiveParameterTypeNameEndingWith(String suffix, {bool strictNullability = false}) {
  return HeimdallPredicate(
    'not receive parameter type name ending with $suffix',
    (item, project) => !item.node.receivesResolvedParameterTypeNameWhere(
      project,
      (typeName) => typeName
          .forTypeNameComparison(strictNullability: strictNullability)
          .endsWith(suffix.forTypeNameComparison(strictNullability: strictNullability)),
    ),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldReceiveParameterTypeNameEndingWith(String suffix, {bool strictNullability = false}) {
  return memberCondition(
    'receive parameter type name ending with $suffix',
    (item, project) => item.node.receivesResolvedParameterTypeNameWhere(
      project,
      (typeName) => typeName
          .forTypeNameComparison(strictNullability: strictNullability)
          .endsWith(suffix.forTypeNameComparison(strictNullability: strictNullability)),
    ),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldNotReceiveParameterTypeNameEndingWith(String suffix, {bool strictNullability = false}) {
  return prohibitedMemberCondition(
    'receive parameter type name ending with $suffix',
    (item, project) => item.node.receivesResolvedParameterTypeNameWhere(
      project,
      (typeName) => typeName
          .forTypeNameComparison(strictNullability: strictNullability)
          .endsWith(suffix.forTypeNameComparison(strictNullability: strictNullability)),
    ),
  );
}
