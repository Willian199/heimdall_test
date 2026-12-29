import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';

/// Predicate-side DSL for executable parameter rules.
extension MemberHaveRequiredNamedParameterPredicateRules on MemberPredicateBuilder {
  /// Selects executable members that have required named parameter [parameterName].
  MemberPredicateBuilder haveRequiredNamedParameter(String parameterName) {
    return satisfy(_hasRequiredNamedParameterPredicate(parameterName));
  }

  /// Selects members that do not satisfy `haveRequiredNamedParameter`.
  MemberPredicateBuilder haveNoRequiredNamedParameter(String parameterName) {
    return satisfy(negativeMemberPredicate(_hasRequiredNamedParameterPredicate(parameterName)));
  }

  /// Selects executable members that have required named parameter every value in [parameterNames].
  MemberPredicateBuilder haveRequiredNamedParameterAllOf(Iterable<String> parameterNames) {
    final valueList = parameterNames.toNonEmptyList('parameterNames');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map(_hasRequiredNamedParameterPredicate),
        description: 'have required named parameter all of ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects executable members that have required named parameter at least one value in [parameterNames].
  MemberPredicateBuilder haveRequiredNamedParameterAnyOf(Iterable<String> parameterNames) {
    final valueList = parameterNames.toNonEmptyList('parameterNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map(_hasRequiredNamedParameterPredicate),
        description: 'have required named parameter any of ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects executable members that have required named parameter none of [parameterNames].
  MemberPredicateBuilder haveRequiredNamedParameterNoneOf(Iterable<String> parameterNames) {
    final valueList = parameterNames.toNonEmptyList('parameterNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map(_hasRequiredNamedParameterPredicate),
        description: 'have required named parameter none of ${valueList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for executable parameter rules.
extension MemberHaveRequiredNamedParameterShouldRules on MemberShouldBuilder {
  /// Requires executable members to have required named parameter [parameterName].
  HeimdallRule<HeimdallMember> haveRequiredNamedParameter(String parameterName) {
    return satisfy(_hasRequiredNamedParameterCondition(parameterName));
  }

  /// Requires members not to satisfy `haveRequiredNamedParameter`.
  HeimdallRule<HeimdallMember> haveNoRequiredNamedParameter(String parameterName) {
    return satisfy(_hasRequiredNamedParameterCondition(parameterName, prohibited: true));
  }

  /// Requires executable members to have required named parameter every value in [parameterNames].
  HeimdallRule<HeimdallMember> haveRequiredNamedParameterAllOf(Iterable<String> parameterNames) {
    final valueList = parameterNames.toNonEmptyList('parameterNames');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(_hasRequiredNamedParameterCondition),
        description: 'have required named parameter all of ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires executable members to have required named parameter at least one value in [parameterNames].
  HeimdallRule<HeimdallMember> haveRequiredNamedParameterAnyOf(Iterable<String> parameterNames) {
    final valueList = parameterNames.toNonEmptyList('parameterNames');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(_hasRequiredNamedParameterCondition),
        description: 'have required named parameter any of ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires executable members to have required named parameter none of [parameterNames].
  HeimdallRule<HeimdallMember> haveRequiredNamedParameterNoneOf(Iterable<String> parameterNames) {
    final valueList = parameterNames.toNonEmptyList('parameterNames');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(_hasRequiredNamedParameterCondition),
        description: 'have required named parameter none of ${valueList.join(', ')}',
      ),
    );
  }
}

HeimdallCondition<HeimdallMember> _hasRequiredNamedParameterCondition(String name, {bool prohibited = false}) =>
    memberPredicateCondition(_hasRequiredNamedParameterPredicate(name), prohibited: prohibited);

HeimdallPredicate<HeimdallMember> _hasRequiredNamedParameterPredicate(String name) => HeimdallPredicate(
  'have required named parameter $name',
  (member, _) => member.parameters.any((parameter) => parameter.name?.lexeme == name && parameter.isRequiredNamed),
);
