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

/// Predicate-side DSL for parameter type-name suffix rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberReceiveParameterTypeNameEndingWithPredicateRules on MemberPredicateBuilder {
  /// Selects executable members that receive a parameter type name ending with [suffix].
  MemberPredicateBuilder receiveParameterTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_memberParameterTypeNameEndsWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `receiveParameterTypeNameEndingWith`.
  MemberPredicateBuilder notReceiveParameterTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      negativeMemberPredicate(
        _memberParameterTypeNameEndsWith(suffix, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects executable members that receive a parameter type name ending with any value in [suffixes].
  MemberPredicateBuilder receiveParameterTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map(
          (value) => _memberParameterTypeNameEndsWith(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'receive any parameter type name ending with ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects executable members that receive parameter type names ending with every value in [suffixes].
  MemberPredicateBuilder receiveParameterTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map(
          (value) => _memberParameterTypeNameEndsWith(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'receive all parameter type names ending with ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects executable members that receive no parameter type name ending with values in [suffixes].
  MemberPredicateBuilder receiveParameterTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map(
          (value) => _memberParameterTypeNameEndsWith(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'receive no parameter type names ending with ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for parameter type-name suffix rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberReceiveParameterTypeNameEndingWithShouldRules on MemberShouldBuilder {
  /// Requires executable members to receive a parameter type name ending with [suffix].
  HeimdallRule<HeimdallMember> receiveParameterTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      _memberShouldReceiveParameterTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage),
    );
  }

  /// Requires members not to satisfy `receiveParameterTypeNameEndingWith`.
  HeimdallRule<HeimdallMember> notReceiveParameterTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      _memberShouldReceiveParameterTypeNameEndingWith(
        suffix,
        prohibited: true,
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Requires executable members to receive a parameter type name ending with any value in [suffixes].
  HeimdallRule<HeimdallMember> receiveParameterTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(
          (value) => _memberShouldReceiveParameterTypeNameEndingWith(
            value,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'receive any parameter type name ending with ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires executable members to receive parameter type names ending with every value in [suffixes].
  HeimdallRule<HeimdallMember> receiveParameterTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(
          (value) => _memberShouldReceiveParameterTypeNameEndingWith(
            value,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'receive all parameter type names ending with ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires executable members to receive no parameter type name ending with values in [suffixes].
  HeimdallRule<HeimdallMember> receiveParameterTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(
          (value) => _memberShouldReceiveParameterTypeNameEndingWith(
            value,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'receive no parameter type names ending with ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberParameterTypeNameEndsWith(
  String suffix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  final expected = suffix;
  return HeimdallPredicate(
    'receive parameter type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.node.receivesResolvedParameterTypeNameWhere(
      project,
      (typeName) => typeName.endsWith(expected),
      model: item,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldReceiveParameterTypeNameEndingWith(
  String suffix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
  bool prohibited = false,
}) => memberPredicateCondition(
  _memberParameterTypeNameEndsWith(suffix, resolution: resolution, fromPackage: fromPackage),
  prohibited: prohibited,
);
