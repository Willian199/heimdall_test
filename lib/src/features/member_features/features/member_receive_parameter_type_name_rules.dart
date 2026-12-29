import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';
import 'package:heimdall_test/src/util/extension/parameters/class_member_extension.dart';

/// Predicate-side DSL for executable parameter type-name rules.
extension MemberReceiveParameterTypeNamePredicateRules on MemberPredicateBuilder {
  /// Selects executable members that receive parameter type name [typeName].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder receiveParameterTypeName(String typeName, {bool strictNullability = false}) {
    return satisfy(_receivesType(typeName, strictNullability: strictNullability));
  }

  /// Selects members that do not satisfy `receiveParameterTypeName`.
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder notReceiveParameterTypeName(String typeName, {bool strictNullability = false}) {
    return satisfy(negativeMemberPredicate(_receivesType(typeName, strictNullability: strictNullability)));
  }

  /// Selects executable members that receive parameter type name every value in [typeNames].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder receiveParameterTypeNameAllOf(Iterable<String> typeNames, {bool strictNullability = false}) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map((name) => _receivesType(name, strictNullability: strictNullability)),
        description: 'receive all parameter type names ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects executable members that receive parameter type name at least one value in [typeNames].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder receiveParameterTypeNameAnyOf(Iterable<String> typeNames, {bool strictNullability = false}) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map((name) => _receivesType(name, strictNullability: strictNullability)),
        description: 'receive any parameter type name ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects executable members that receive none of the parameter type names in [typeNames].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder receiveParameterTypeNameNoneOf(Iterable<String> typeNames, {bool strictNullability = false}) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map((name) => _receivesType(name, strictNullability: strictNullability)),
        description: 'receive no parameter type names ${valueList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for executable parameter type-name rules.
extension MemberReceiveParameterTypeNameShouldRules on MemberShouldBuilder {
  /// Requires executable members to receive parameter type name [typeName].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> receiveParameterTypeName(String typeName, {bool strictNullability = false}) {
    return satisfy(_requiresType(typeName, strictNullability: strictNullability));
  }

  /// Requires members not to satisfy `receiveParameterTypeName`.
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> notReceiveParameterTypeName(String typeName, {bool strictNullability = false}) {
    return satisfy(_requiresType(typeName, strictNullability: strictNullability, prohibited: true));
  }

  /// Requires executable members to receive parameter type name every value in [typeNames].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> receiveParameterTypeNameAllOf(Iterable<String> typeNames, {bool strictNullability = false}) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map((name) => _requiresType(name, strictNullability: strictNullability)),
        description: 'receive all parameter type names ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires executable members to receive parameter type name at least one value in [typeNames].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> receiveParameterTypeNameAnyOf(Iterable<String> typeNames, {bool strictNullability = false}) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map((name) => _requiresType(name, strictNullability: strictNullability)),
        description: 'receive any parameter type name ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires executable members to receive none of the parameter type names in [typeNames].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> receiveParameterTypeNameNoneOf(Iterable<String> typeNames, {bool strictNullability = false}) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map((name) => _requiresType(name, strictNullability: strictNullability)),
        description: 'receive no parameter type names ${valueList.join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _receivesType(String typeName, {required bool strictNullability}) => HeimdallPredicate(
  'receive parameter type name $typeName',
  (item, project) => item.node.receivesResolvedParameterTypeNameWhere(
    project,
    (actual) => ParameterTypeProcessor.parameterTypeNameMatches(actual, typeName, strictNullability: strictNullability),
    model: item,
  ),
);

HeimdallCondition<HeimdallMember> _requiresType(String typeName, {required bool strictNullability, bool prohibited = false}) =>
    memberPredicateCondition(_receivesType(typeName, strictNullability: strictNullability), prohibited: prohibited);
