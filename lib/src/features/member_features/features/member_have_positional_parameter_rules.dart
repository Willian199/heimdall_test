import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';

/// Predicate-side DSL for executable parameter rules.
extension MemberHavePositionalParameterPredicateRules on MemberPredicateBuilder {
  /// Selects executable members that have positional parameter [parameterName].
  MemberPredicateBuilder havePositionalParameter(String parameterName) {
    return satisfy(_hasPositionalParameterPredicate(parameterName));
  }

  /// Selects members that do not satisfy `havePositionalParameter`.
  MemberPredicateBuilder haveNoPositionalParameter(String parameterName) {
    return satisfy(negativeMemberPredicate(_hasPositionalParameterPredicate(parameterName)));
  }

  /// Selects executable members that have positional parameter every value in [parameterNames].
  MemberPredicateBuilder havePositionalParameterAllOf(Iterable<String> parameterNames) {
    final valueList = parameterNames.toNonEmptyList('parameterNames');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map(_hasPositionalParameterPredicate),
        description: 'have positional parameter all of ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects executable members that have positional parameter at least one value in [parameterNames].
  MemberPredicateBuilder havePositionalParameterAnyOf(Iterable<String> parameterNames) {
    final valueList = parameterNames.toNonEmptyList('parameterNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map(_hasPositionalParameterPredicate),
        description: 'have positional parameter any of ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects executable members that have positional parameter none of [parameterNames].
  MemberPredicateBuilder havePositionalParameterNoneOf(Iterable<String> parameterNames) {
    final valueList = parameterNames.toNonEmptyList('parameterNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map(_hasPositionalParameterPredicate),
        description: 'have positional parameter none of ${valueList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for executable parameter rules.
extension MemberHavePositionalParameterShouldRules on MemberShouldBuilder {
  /// Requires executable members to have positional parameter [parameterName].
  HeimdallRule<HeimdallMember> havePositionalParameter(String parameterName) {
    return satisfy(_hasPositionalParameterCondition(parameterName));
  }

  /// Requires members not to satisfy `havePositionalParameter`.
  HeimdallRule<HeimdallMember> haveNoPositionalParameter(String parameterName) {
    return satisfy(_hasPositionalParameterCondition(parameterName, prohibited: true));
  }

  /// Requires executable members to have positional parameter every value in [parameterNames].
  HeimdallRule<HeimdallMember> havePositionalParameterAllOf(Iterable<String> parameterNames) {
    final valueList = parameterNames.toNonEmptyList('parameterNames');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(_hasPositionalParameterCondition),
        description: 'have positional parameter all of ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires executable members to have positional parameter at least one value in [parameterNames].
  HeimdallRule<HeimdallMember> havePositionalParameterAnyOf(Iterable<String> parameterNames) {
    final valueList = parameterNames.toNonEmptyList('parameterNames');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(_hasPositionalParameterCondition),
        description: 'have positional parameter any of ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires executable members to have positional parameter none of [parameterNames].
  HeimdallRule<HeimdallMember> havePositionalParameterNoneOf(Iterable<String> parameterNames) {
    final valueList = parameterNames.toNonEmptyList('parameterNames');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(_hasPositionalParameterCondition),
        description: 'have positional parameter none of ${valueList.join(', ')}',
      ),
    );
  }
}

HeimdallCondition<HeimdallMember> _hasPositionalParameterCondition(String name, {bool prohibited = false}) =>
    memberPredicateCondition(_hasPositionalParameterPredicate(name), prohibited: prohibited);

HeimdallPredicate<HeimdallMember> _hasPositionalParameterPredicate(String name) => HeimdallPredicate(
  'have positional parameter $name',
  (member, _) => member.parameters.any((parameter) => parameter.name?.lexeme == name && parameter.isPositional),
);
