import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';

/// Dynamic values permit checked downcasts by default. Set
/// allowDynamicDowncast: false to require static compatibility instead.
/// Predicate-side DSL for return type assignability rules.
extension MemberHaveReturnTypeAssignableToPredicateRules on MemberPredicateBuilder {
  /// Selects members whose return type is assignable to [typeName].
  MemberPredicateBuilder haveReturnTypeAssignableTo(String typeName, {bool allowDynamicDowncast = true}) {
    return satisfy(_memberHasReturnTypeAssignableTo(typeName, allowDynamicDowncast: allowDynamicDowncast));
  }

  /// Selects members that do not satisfy `haveReturnTypeAssignableTo`.
  MemberPredicateBuilder notHaveReturnTypeAssignableTo(String typeName, {bool allowDynamicDowncast = true}) {
    return satisfy(negativeMemberPredicate(_memberHasReturnTypeAssignableTo(typeName, allowDynamicDowncast: allowDynamicDowncast)));
  }

  /// Selects members whose return type is assignable to at least one value in [typeNames].
  MemberPredicateBuilder haveReturnTypeAssignableToAnyOf(Iterable<String> typeNames, {bool allowDynamicDowncast = true}) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map((value) => _memberHasReturnTypeAssignableTo(value, allowDynamicDowncast: allowDynamicDowncast)),
        description: 'have return type assignable to any of ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects members whose return type is assignable to every value in [typeNames].
  MemberPredicateBuilder haveReturnTypeAssignableToAllOf(Iterable<String> typeNames, {bool allowDynamicDowncast = true}) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map((value) => _memberHasReturnTypeAssignableTo(value, allowDynamicDowncast: allowDynamicDowncast)),
        description: 'have return type assignable to all of ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects members whose return type is assignable to none of [typeNames].
  MemberPredicateBuilder haveReturnTypeAssignableToNoneOf(Iterable<String> typeNames, {bool allowDynamicDowncast = true}) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map((value) => _memberHasReturnTypeAssignableTo(value, allowDynamicDowncast: allowDynamicDowncast)),
        description: 'have return type assignable to none of ${valueList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for return type assignability rules.
extension MemberHaveReturnTypeAssignableToShouldRules on MemberShouldBuilder {
  /// Requires a return type assignable to [typeName].
  HeimdallRule<HeimdallMember> haveReturnTypeAssignableTo(String typeName, {bool allowDynamicDowncast = true}) {
    return satisfy(_memberShouldHaveReturnTypeAssignableTo(typeName, allowDynamicDowncast: allowDynamicDowncast));
  }

  /// Requires members not to satisfy `haveReturnTypeAssignableTo`.
  HeimdallRule<HeimdallMember> notHaveReturnTypeAssignableTo(String typeName, {bool allowDynamicDowncast = true}) {
    return satisfy(_memberShouldHaveReturnTypeAssignableTo(typeName, allowDynamicDowncast: allowDynamicDowncast, prohibited: true));
  }

  /// Requires a return type assignable to at least one value in [typeNames].
  HeimdallRule<HeimdallMember> haveReturnTypeAssignableToAnyOf(Iterable<String> typeNames, {bool allowDynamicDowncast = true}) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map((value) => _memberShouldHaveReturnTypeAssignableTo(value, allowDynamicDowncast: allowDynamicDowncast)),
        description: 'have return type assignable to any of ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires a return type assignable to every value in [typeNames].
  HeimdallRule<HeimdallMember> haveReturnTypeAssignableToAllOf(Iterable<String> typeNames, {bool allowDynamicDowncast = true}) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map((value) => _memberShouldHaveReturnTypeAssignableTo(value, allowDynamicDowncast: allowDynamicDowncast)),
        description: 'have return type assignable to all of ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires a return type assignable to none of [typeNames].
  HeimdallRule<HeimdallMember> haveReturnTypeAssignableToNoneOf(Iterable<String> typeNames, {bool allowDynamicDowncast = true}) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map((value) => _memberShouldHaveReturnTypeAssignableTo(value, allowDynamicDowncast: allowDynamicDowncast)),
        description: 'have return type assignable to none of ${valueList.join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberHasReturnTypeAssignableTo(String typeName, {bool allowDynamicDowncast = true}) {
  return HeimdallPredicate(
    'have return type assignable to $typeName',
    (item, project) {
      final actual = project.staticTypes.returnType(item.node, owner: item.owner);
      return actual != null &&
          TypeAssignability.isAssignableTypeUse(
            actual,
            TypeUse.query(text: typeName, source: item.owner.node),
            project,
            allowDynamicDowncast: allowDynamicDowncast,
          );
    },
  );
}

HeimdallCondition<HeimdallMember> _memberShouldHaveReturnTypeAssignableTo(
  String typeName, {
  required bool allowDynamicDowncast,
  bool prohibited = false,
}) => memberPredicateCondition(_memberHasReturnTypeAssignableTo(typeName, allowDynamicDowncast: allowDynamicDowncast), prohibited: prohibited);
