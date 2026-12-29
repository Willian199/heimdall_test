import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';

/// Predicate-side DSL for executable parameter rules.
extension MemberHaveRequiredParameterPredicateRules on MemberPredicateBuilder {
  /// Selects executable members that have required parameter [parameterName].
  MemberPredicateBuilder haveRequiredParameter(String parameterName) {
    return satisfy(_hasRequiredParameterPredicate(parameterName));
  }

  /// Selects members that do not satisfy `haveRequiredParameter`.
  MemberPredicateBuilder haveNoRequiredParameter(String parameterName) {
    return satisfy(negativeMemberPredicate(_hasRequiredParameterPredicate(parameterName)));
  }

  /// Selects executable members that have required parameter every value in [parameterNames].
  MemberPredicateBuilder haveRequiredParameterAllOf(Iterable<String> parameterNames) {
    final valueList = parameterNames.toNonEmptyList('parameterNames');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map(_hasRequiredParameterPredicate),
        description: 'have required parameter all of ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects executable members that have required parameter at least one value in [parameterNames].
  MemberPredicateBuilder haveRequiredParameterAnyOf(Iterable<String> parameterNames) {
    final valueList = parameterNames.toNonEmptyList('parameterNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map(_hasRequiredParameterPredicate),
        description: 'have required parameter any of ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects executable members that have required parameter none of [parameterNames].
  MemberPredicateBuilder haveRequiredParameterNoneOf(Iterable<String> parameterNames) {
    final valueList = parameterNames.toNonEmptyList('parameterNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map(_hasRequiredParameterPredicate),
        description: 'have required parameter none of ${valueList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for executable parameter rules.
extension MemberHaveRequiredParameterShouldRules on MemberShouldBuilder {
  /// Requires executable members to have required parameter [parameterName].
  HeimdallRule<HeimdallMember> haveRequiredParameter(String parameterName) {
    return satisfy(_hasRequiredParameterCondition(parameterName));
  }

  /// Requires members not to satisfy `haveRequiredParameter`.
  HeimdallRule<HeimdallMember> haveNoRequiredParameter(String parameterName) {
    return satisfy(_hasRequiredParameterCondition(parameterName, prohibited: true));
  }

  /// Requires executable members to have required parameter every value in [parameterNames].
  HeimdallRule<HeimdallMember> haveRequiredParameterAllOf(Iterable<String> parameterNames) {
    final valueList = parameterNames.toNonEmptyList('parameterNames');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(_hasRequiredParameterCondition),
        description: 'have required parameter all of ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires executable members to have required parameter at least one value in [parameterNames].
  HeimdallRule<HeimdallMember> haveRequiredParameterAnyOf(Iterable<String> parameterNames) {
    final valueList = parameterNames.toNonEmptyList('parameterNames');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(_hasRequiredParameterCondition),
        description: 'have required parameter any of ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires executable members to have required parameter none of [parameterNames].
  HeimdallRule<HeimdallMember> haveRequiredParameterNoneOf(Iterable<String> parameterNames) {
    final valueList = parameterNames.toNonEmptyList('parameterNames');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(_hasRequiredParameterCondition),
        description: 'have required parameter none of ${valueList.join(', ')}',
      ),
    );
  }
}

HeimdallCondition<HeimdallMember> _hasRequiredParameterCondition(String name, {bool prohibited = false}) =>
    memberPredicateCondition(_hasRequiredParameterPredicate(name), prohibited: prohibited);

HeimdallPredicate<HeimdallMember> _hasRequiredParameterPredicate(String name) => HeimdallPredicate(
  'have required parameter $name',
  (member, _) => member.parameters.any((parameter) => parameter.name?.lexeme == name && parameter.isRequired),
);
