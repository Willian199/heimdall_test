import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/mapper/model/heimdall_member.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';
import 'package:heimdall_test/src/util/extension/parameters/class_member_extension.dart';

/// Dynamic values permit checked downcasts by default. Set
/// allowDynamicDowncast: false to require static compatibility instead.
/// Predicate-side DSL for executable parameter assignability rules.
extension MemberReceiveParameterAssignableToPredicateRules on MemberPredicateBuilder {
  /// Selects executable members that receive a parameter assignable to [typeName].
  MemberPredicateBuilder receiveParameterAssignableTo(String typeName, {bool allowDynamicDowncast = true}) {
    return satisfy(_memberReceivesParameterAssignableTo(typeName, allowDynamicDowncast: allowDynamicDowncast));
  }

  /// Selects members that do not satisfy `receiveParameterAssignableTo`.
  MemberPredicateBuilder notReceiveParameterAssignableTo(String typeName, {bool allowDynamicDowncast = true}) {
    return satisfy(_memberDoesNotReceiveParameterAssignableTo(typeName, allowDynamicDowncast: allowDynamicDowncast));
  }

  /// Selects executable members that receive a parameter assignable to at least one value in [typeNames].
  MemberPredicateBuilder receiveParameterAssignableToAnyOf(Iterable<String> typeNames, {bool allowDynamicDowncast = true}) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map((value) => _memberReceivesParameterAssignableTo(value, allowDynamicDowncast: allowDynamicDowncast)),
        description: 'receive parameter assignable to any of ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects executable members that receive parameters assignable to every value in [typeNames].
  MemberPredicateBuilder receiveParameterAssignableToAllOf(Iterable<String> typeNames, {bool allowDynamicDowncast = true}) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map((value) => _memberReceivesParameterAssignableTo(value, allowDynamicDowncast: allowDynamicDowncast)),
        description: 'receive parameter assignable to all of ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects executable members that receive no parameter assignable to [typeNames].
  MemberPredicateBuilder receiveParameterAssignableToNoneOf(Iterable<String> typeNames, {bool allowDynamicDowncast = true}) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map((value) => _memberReceivesParameterAssignableTo(value, allowDynamicDowncast: allowDynamicDowncast)),
        description: 'receive parameter assignable to none of ${valueList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for executable parameter assignability rules.
extension MemberReceiveParameterAssignableToShouldRules on MemberShouldBuilder {
  /// Requires executable members to receive a parameter assignable to [typeName].
  HeimdallRule<HeimdallMember> receiveParameterAssignableTo(String typeName, {bool allowDynamicDowncast = true}) {
    return satisfy(_memberShouldReceiveParameterAssignableTo(typeName, allowDynamicDowncast: allowDynamicDowncast));
  }

  /// Requires members not to satisfy `receiveParameterAssignableTo`.
  HeimdallRule<HeimdallMember> notReceiveParameterAssignableTo(String typeName, {bool allowDynamicDowncast = true}) {
    return satisfy(_memberShouldNotReceiveParameterAssignableTo(typeName, allowDynamicDowncast: allowDynamicDowncast));
  }

  /// Requires executable members to receive a parameter assignable to at least one value in [typeNames].
  HeimdallRule<HeimdallMember> receiveParameterAssignableToAnyOf(Iterable<String> typeNames, {bool allowDynamicDowncast = true}) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map((value) => _memberShouldReceiveParameterAssignableTo(value, allowDynamicDowncast: allowDynamicDowncast)),
        description: 'receive parameter assignable to any of ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires executable members to receive parameters assignable to every value in [typeNames].
  HeimdallRule<HeimdallMember> receiveParameterAssignableToAllOf(Iterable<String> typeNames, {bool allowDynamicDowncast = true}) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map((value) => _memberShouldReceiveParameterAssignableTo(value, allowDynamicDowncast: allowDynamicDowncast)),
        description: 'receive parameter assignable to all of ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires executable members to receive no parameter assignable to [typeNames].
  HeimdallRule<HeimdallMember> receiveParameterAssignableToNoneOf(Iterable<String> typeNames, {bool allowDynamicDowncast = true}) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map((value) => _memberShouldReceiveParameterAssignableTo(value, allowDynamicDowncast: allowDynamicDowncast)),
        description: 'receive parameter assignable to none of ${valueList.join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberReceivesParameterAssignableTo(String typeName, {bool allowDynamicDowncast = true}) {
  return HeimdallPredicate(
    'receive parameter assignable to $typeName',
    (item, project) => item.node.receivesParameterAssignableTo(project, typeName, allowDynamicDowncast: allowDynamicDowncast),
  );
}

HeimdallPredicate<HeimdallMember> _memberDoesNotReceiveParameterAssignableTo(String typeName, {bool allowDynamicDowncast = true}) {
  return HeimdallPredicate(
    'not receive parameter assignable to $typeName',
    (item, project) => !item.node.receivesParameterAssignableTo(project, typeName, allowDynamicDowncast: allowDynamicDowncast),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldReceiveParameterAssignableTo(String typeName, {bool allowDynamicDowncast = true}) {
  return memberCondition(
    'receive parameter assignable to $typeName',
    (item, project) => item.node.receivesParameterAssignableTo(project, typeName, allowDynamicDowncast: allowDynamicDowncast),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldNotReceiveParameterAssignableTo(String typeName, {bool allowDynamicDowncast = true}) {
  return prohibitedMemberCondition(
    'receive parameter assignable to $typeName',
    (item, project) => item.node.receivesParameterAssignableTo(project, typeName, allowDynamicDowncast: allowDynamicDowncast),
  );
}
