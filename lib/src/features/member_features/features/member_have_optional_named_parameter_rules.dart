import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';

/// Predicate-side DSL for executable parameter rules.
extension MemberHaveOptionalNamedParameterPredicateRules on MemberPredicateBuilder {
  /// Selects executable members that have optional named parameter [parameterName].
  MemberPredicateBuilder haveOptionalNamedParameter(String parameterName) {
    return satisfy(_hasOptionalNamedParameterPredicate(parameterName));
  }

  /// Selects members that do not satisfy `haveOptionalNamedParameter`.
  MemberPredicateBuilder haveNoOptionalNamedParameter(String parameterName) {
    return satisfy(negativeMemberPredicate(_hasOptionalNamedParameterPredicate(parameterName)));
  }

  /// Selects executable members that have optional named parameter every value in [parameterNames].
  MemberPredicateBuilder haveOptionalNamedParameterAllOf(Iterable<String> parameterNames) {
    final valueList = parameterNames.toNonEmptyList('parameterNames');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map(_hasOptionalNamedParameterPredicate),
        description: 'have optional named parameter all of ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects executable members that have optional named parameter at least one value in [parameterNames].
  MemberPredicateBuilder haveOptionalNamedParameterAnyOf(Iterable<String> parameterNames) {
    final valueList = parameterNames.toNonEmptyList('parameterNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map(_hasOptionalNamedParameterPredicate),
        description: 'have optional named parameter any of ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects executable members that have optional named parameter none of [parameterNames].
  MemberPredicateBuilder haveOptionalNamedParameterNoneOf(Iterable<String> parameterNames) {
    final valueList = parameterNames.toNonEmptyList('parameterNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map(_hasOptionalNamedParameterPredicate),
        description: 'have optional named parameter none of ${valueList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for executable parameter rules.
extension MemberHaveOptionalNamedParameterShouldRules on MemberShouldBuilder {
  /// Requires executable members to have optional named parameter [parameterName].
  HeimdallRule<HeimdallMember> haveOptionalNamedParameter(String parameterName) {
    return satisfy(_hasOptionalNamedParameterCondition(parameterName));
  }

  /// Requires members not to satisfy `haveOptionalNamedParameter`.
  HeimdallRule<HeimdallMember> haveNoOptionalNamedParameter(String parameterName) {
    return satisfy(_hasOptionalNamedParameterCondition(parameterName, prohibited: true));
  }

  /// Requires executable members to have optional named parameter every value in [parameterNames].
  HeimdallRule<HeimdallMember> haveOptionalNamedParameterAllOf(Iterable<String> parameterNames) {
    final valueList = parameterNames.toNonEmptyList('parameterNames');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(_hasOptionalNamedParameterCondition),
        description: 'have optional named parameter all of ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires executable members to have optional named parameter at least one value in [parameterNames].
  HeimdallRule<HeimdallMember> haveOptionalNamedParameterAnyOf(Iterable<String> parameterNames) {
    final valueList = parameterNames.toNonEmptyList('parameterNames');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(_hasOptionalNamedParameterCondition),
        description: 'have optional named parameter any of ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires executable members to have optional named parameter none of [parameterNames].
  HeimdallRule<HeimdallMember> haveOptionalNamedParameterNoneOf(Iterable<String> parameterNames) {
    final valueList = parameterNames.toNonEmptyList('parameterNames');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(_hasOptionalNamedParameterCondition),
        description: 'have optional named parameter none of ${valueList.join(', ')}',
      ),
    );
  }
}

HeimdallCondition<HeimdallMember> _hasOptionalNamedParameterCondition(String name, {bool prohibited = false}) =>
    memberPredicateCondition(_hasOptionalNamedParameterPredicate(name), prohibited: prohibited);

HeimdallPredicate<HeimdallMember> _hasOptionalNamedParameterPredicate(String name) => HeimdallPredicate(
  'have optional named parameter $name',
  (member, _) => member.parameters.any((parameter) => parameter.name?.lexeme == name && parameter.isOptionalNamed),
);
