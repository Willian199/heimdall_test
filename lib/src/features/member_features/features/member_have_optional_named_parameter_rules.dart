import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/mapper/model/heimdall_member.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';

/// Predicate-side DSL for executable parameter rules.
extension MemberHaveOptionalNamedParameterPredicateRules on MemberPredicateBuilder {
  /// Selects executable members that have optional named parameter [parameterName].
  MemberPredicateBuilder haveOptionalNamedParameter(String parameterName) {
    return satisfy(_hasOptionalNamedParameterPredicate(parameterName));
  }

  /// Selects members that do not satisfy `haveOptionalNamedParameter`.
  MemberPredicateBuilder haveNoOptionalNamedParameter(String parameterName) {
    return satisfy(_memberDoesNotHaveOptionalNamedParameter(parameterName));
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
    return satisfy(_memberShouldNotHaveOptionalNamedParameter(parameterName));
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

HeimdallCondition<HeimdallMember> _hasOptionalNamedParameterCondition(String value) {
  return memberCondition(
    'have optional named parameter $value',
    (item, _) => _memberHasOptionalNamedParameter(item, value),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldNotHaveOptionalNamedParameter(String parameterName) {
  return prohibitedMemberCondition(
    'have optional named parameter $parameterName',
    (item, _) => _memberHasOptionalNamedParameter(item, parameterName),
  );
}

HeimdallPredicate<HeimdallMember> _hasOptionalNamedParameterPredicate(String value) {
  return HeimdallPredicate(
    'have optional named parameter $value',
    (item, project) => _memberHasOptionalNamedParameter(item, value),
  );
}

HeimdallPredicate<HeimdallMember> _memberDoesNotHaveOptionalNamedParameter(String parameterName) {
  return HeimdallPredicate(
    'not have optional named parameter $parameterName',
    (item, project) => !_memberHasOptionalNamedParameter(item, parameterName),
  );
}

/// Returns `true` when [member] declares an optional named parameter.
bool _memberHasOptionalNamedParameter(
  HeimdallMember member,
  String parameterName,
) {
  return member.parameters.any(
    (parameter) => parameter.name?.lexeme == parameterName && parameter.isOptionalNamed,
  );
}
