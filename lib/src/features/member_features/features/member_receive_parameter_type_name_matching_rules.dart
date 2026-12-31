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

/// Predicate-side DSL for parameter type-name pattern rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberReceiveParameterTypeNameMatchingPredicateRules on MemberPredicateBuilder {
  /// Selects executable members that receive a parameter type name matching [pattern].
  MemberPredicateBuilder receiveParameterTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_memberParameterTypeNameMatches(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `receiveParameterTypeNameMatching`.
  MemberPredicateBuilder notReceiveParameterTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      negativeMemberPredicate(
        _memberParameterTypeNameMatches(pattern, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects executable members that receive a parameter type name matching any pattern in [patterns].
  MemberPredicateBuilder receiveParameterTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map(
          (value) => _memberParameterTypeNameMatches(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'receive any parameter type name matching ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects executable members that receive parameter type names matching every pattern in [patterns].
  MemberPredicateBuilder receiveParameterTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map(
          (value) => _memberParameterTypeNameMatches(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'receive all parameter type names matching ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects executable members that receive no parameter type name matching [patterns].
  MemberPredicateBuilder receiveParameterTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map(
          (value) => _memberParameterTypeNameMatches(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'receive no parameter type names matching ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

/// Condition-side DSL for parameter type-name pattern rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberReceiveParameterTypeNameMatchingShouldRules on MemberShouldBuilder {
  /// Requires executable members to receive a parameter type name matching [pattern].
  HeimdallRule<HeimdallMember> receiveParameterTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      _memberShouldReceiveParameterTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage),
    );
  }

  /// Requires members not to satisfy `receiveParameterTypeNameMatching`.
  HeimdallRule<HeimdallMember> notReceiveParameterTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      _memberShouldReceiveParameterTypeNameMatching(
        pattern,
        prohibited: true,
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Requires executable members to receive a parameter type name matching any pattern in [patterns].
  HeimdallRule<HeimdallMember> receiveParameterTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(
          (value) => _memberShouldReceiveParameterTypeNameMatching(
            value,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'receive any parameter type name matching ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires executable members to receive parameter type names matching every pattern in [patterns].
  HeimdallRule<HeimdallMember> receiveParameterTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(
          (value) => _memberShouldReceiveParameterTypeNameMatching(
            value,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'receive all parameter type names matching ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires executable members to receive no parameter type name matching [patterns].
  HeimdallRule<HeimdallMember> receiveParameterTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(
          (value) => _memberShouldReceiveParameterTypeNameMatching(
            value,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'receive no parameter type names matching ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberParameterTypeNameMatches(
  RegExp pattern, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'receive parameter type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.node.receivesResolvedParameterTypeNameWhere(
      project,
      (typeName) => pattern.hasMatch(typeName),
      model: item,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldReceiveParameterTypeNameMatching(
  RegExp pattern, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
  bool prohibited = false,
}) => memberPredicateCondition(
  _memberParameterTypeNameMatches(pattern, resolution: resolution, fromPackage: fromPackage),
  prohibited: prohibited,
);
