import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/mapper/model/heimdall_member.dart';
import 'package:heimdall_test/src/util/extension/class_member_extension.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';

/// Predicate-side DSL for raw method return type rules.
extension MemberHaveReturnTypePredicateRules on MemberPredicateBuilder {
  /// Selects members with textual method return type [type].
  MemberPredicateBuilder haveReturnType(String type) {
    return satisfy(_memberHasReturnType(type));
  }

  /// Selects members that do not satisfy `haveReturnType`.
  MemberPredicateBuilder notHaveReturnType(String type) {
    return satisfy(
      HeimdallPredicate(
        'not have return type $type',
        (item, project) => item.node.returnTypeName != type,
      ),
    );
  }

  /// Selects members with any raw method return type in [types].
  MemberPredicateBuilder haveReturnTypeEqualToAnyOf(Iterable<String> types) {
    final typeList = types.toNonEmptyList('types');
    return satisfy(
      HeimdallPredicate.anyOf(
        typeList.map(_memberHasReturnType),
        description: 'have any raw return type ${typeList.join(', ')}',
      ),
    );
  }

  /// Selects members with every raw method return type in [types].
  MemberPredicateBuilder haveReturnTypeEqualToAllOf(Iterable<String> types) {
    final typeList = types.toNonEmptyList('types');
    return satisfy(
      HeimdallPredicate.allOf(
        typeList.map(_memberHasReturnType),
        description: 'have all raw return types ${typeList.join(', ')}',
      ),
    );
  }

  /// Selects members with none of the raw method return types in [types].
  MemberPredicateBuilder haveReturnTypeEqualToNoneOf(Iterable<String> types) {
    final typeList = types.toNonEmptyList('types');
    return satisfy(
      HeimdallPredicate.noneOf(
        typeList.map(_memberHasReturnType),
        description: 'have no raw return type ${typeList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for raw method return type rules.
extension MemberHaveReturnTypeShouldRules on MemberShouldBuilder {
  /// Requires members to have textual method return type [type].
  HeimdallRule<HeimdallMember> haveReturnType(String type) {
    return satisfy(_memberShouldHaveReturnType(type));
  }

  /// Requires members not to satisfy `haveReturnType`.
  HeimdallRule<HeimdallMember> notHaveReturnType(String type) {
    return satisfy(
      prohibitedMemberCondition(
        'have return type $type',
        (item, project) => item.node.returnTypeName == type,
      ),
    );
  }

  /// Requires members to have any raw method return type in [types].
  HeimdallRule<HeimdallMember> haveReturnTypeEqualToAnyOf(Iterable<String> types) {
    final typeList = types.toNonEmptyList('types');
    return satisfy(
      HeimdallCondition.anyOf(
        typeList.map(_memberShouldHaveReturnType),
        description: 'have any raw return type ${typeList.join(', ')}',
      ),
    );
  }

  /// Requires members to have every raw method return type in [types].
  HeimdallRule<HeimdallMember> haveReturnTypeEqualToAllOf(Iterable<String> types) {
    final typeList = types.toNonEmptyList('types');
    return satisfy(
      HeimdallCondition.allOf(
        typeList.map(_memberShouldHaveReturnType),
        description: 'have all raw return types ${typeList.join(', ')}',
      ),
    );
  }

  /// Requires members to have none of the raw method return types in [types].
  HeimdallRule<HeimdallMember> haveReturnTypeEqualToNoneOf(Iterable<String> types) {
    final typeList = types.toNonEmptyList('types');
    return satisfy(
      HeimdallCondition.noneOf(
        typeList.map(_memberShouldHaveReturnType),
        description: 'have no raw return type ${typeList.join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberHasReturnType(String type) {
  return HeimdallPredicate(
    'have raw return type $type',
    (item, _) => item.node.returnTypeName == type,
  );
}

HeimdallCondition<HeimdallMember> _memberShouldHaveReturnType(String type) {
  return memberCondition(
    'have raw return type $type',
    (item, _) => item.node.returnTypeName == type,
  );
}
