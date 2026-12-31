import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';
import 'package:heimdall_test/src/util/extension/parameters/class_member_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for parameter type-name prefix rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberReceiveParameterTypeNameStartingWithPredicateRules on MemberPredicateBuilder {
  /// Selects executable members that receive a parameter type name starting with [prefix].
  MemberPredicateBuilder receiveParameterTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      _memberParameterTypeNameStartsWith(prefix, resolution: resolution, fromPackage: fromPackage),
    );
  }

  /// Selects members that do not satisfy `receiveParameterTypeNameStartingWith`.
  MemberPredicateBuilder notReceiveParameterTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      negativeMemberPredicate(
        _memberParameterTypeNameStartsWith(prefix, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects executable members that receive a parameter type name starting with any value in [prefixes].
  MemberPredicateBuilder receiveParameterTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map(
          (value) => _memberParameterTypeNameStartsWith(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'receive any parameter type name starting with ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects executable members that receive parameter type names starting with every value in [prefixes].
  MemberPredicateBuilder receiveParameterTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map(
          (value) => _memberParameterTypeNameStartsWith(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'receive all parameter type names starting with ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects executable members that receive no parameter type name starting with values in [prefixes].
  MemberPredicateBuilder receiveParameterTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map(
          (value) => _memberParameterTypeNameStartsWith(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'receive no parameter type names starting with ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for parameter type-name prefix rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberReceiveParameterTypeNameStartingWithShouldRules on MemberShouldBuilder {
  /// Requires executable members to receive a parameter type name starting with [prefix].
  HeimdallRule<HeimdallMember> receiveParameterTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      _memberShouldReceiveParameterTypeNameStartingWith(
        prefix,
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Requires members not to satisfy `receiveParameterTypeNameStartingWith`.
  HeimdallRule<HeimdallMember> notReceiveParameterTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      _memberShouldReceiveParameterTypeNameStartingWith(
        prefix,
        prohibited: true,
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Requires executable members to receive a parameter type name starting with any value in [prefixes].
  HeimdallRule<HeimdallMember> receiveParameterTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(
          (value) => _memberShouldReceiveParameterTypeNameStartingWith(
            value,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'receive any parameter type name starting with ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires executable members to receive parameter type names starting with every value in [prefixes].
  HeimdallRule<HeimdallMember> receiveParameterTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(
          (value) => _memberShouldReceiveParameterTypeNameStartingWith(
            value,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'receive all parameter type names starting with ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires executable members to receive no parameter type name starting with values in [prefixes].
  HeimdallRule<HeimdallMember> receiveParameterTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(
          (value) => _memberShouldReceiveParameterTypeNameStartingWith(
            value,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'receive no parameter type names starting with ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberParameterTypeNameStartsWith(
  String prefix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  final expected = prefix;
  return HeimdallPredicate(
    'receive parameter type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.node.receivesResolvedParameterTypeNameWhere(
      project,
      (typeName) => typeName.startsWith(expected),
      model: item,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldReceiveParameterTypeNameStartingWith(
  String prefix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
  bool prohibited = false,
}) => memberPredicateCondition(
  _memberParameterTypeNameStartsWith(prefix, resolution: resolution, fromPackage: fromPackage),
  prohibited: prohibited,
);
