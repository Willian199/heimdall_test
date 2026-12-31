import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Dynamic values permit checked downcasts by default. Set
/// allowDynamicDowncast: false to require static compatibility instead.
/// Predicate-side DSL for return type assignability rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberHaveReturnTypeAssignableToPredicateRules on MemberPredicateBuilder {
  /// Selects members whose return type is assignable to [typeName].
  MemberPredicateBuilder haveReturnTypeAssignableTo(
    String typeName, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    return satisfy(
      _memberHasReturnTypeAssignableTo(typeName, allowDynamicDowncast: allowDynamicDowncast, resolution: resolution, fromPackage: fromPackage),
    );
  }

  /// Selects members that do not satisfy `haveReturnTypeAssignableTo`.
  MemberPredicateBuilder notHaveReturnTypeAssignableTo(
    String typeName, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    return satisfy(
      negativeMemberPredicate(
        _memberHasReturnTypeAssignableTo(typeName, allowDynamicDowncast: allowDynamicDowncast, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects members whose return type is assignable to at least one value in [typeNames].
  MemberPredicateBuilder haveReturnTypeAssignableToAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map(
          (value) =>
              _memberHasReturnTypeAssignableTo(value, allowDynamicDowncast: allowDynamicDowncast, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have return type assignable to any of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members whose return type is assignable to every value in [typeNames].
  MemberPredicateBuilder haveReturnTypeAssignableToAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map(
          (value) =>
              _memberHasReturnTypeAssignableTo(value, allowDynamicDowncast: allowDynamicDowncast, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have return type assignable to all of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members whose return type is assignable to none of [typeNames].
  MemberPredicateBuilder haveReturnTypeAssignableToNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map(
          (value) =>
              _memberHasReturnTypeAssignableTo(value, allowDynamicDowncast: allowDynamicDowncast, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have return type assignable to none of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for return type assignability rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberHaveReturnTypeAssignableToShouldRules on MemberShouldBuilder {
  /// Requires a return type assignable to [typeName].
  HeimdallRule<HeimdallMember> haveReturnTypeAssignableTo(
    String typeName, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    return satisfy(
      _memberShouldHaveReturnTypeAssignableTo(typeName, allowDynamicDowncast: allowDynamicDowncast, resolution: resolution, fromPackage: fromPackage),
    );
  }

  /// Requires members not to satisfy `haveReturnTypeAssignableTo`.
  HeimdallRule<HeimdallMember> notHaveReturnTypeAssignableTo(
    String typeName, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    return satisfy(
      _memberShouldHaveReturnTypeAssignableTo(
        typeName,
        allowDynamicDowncast: allowDynamicDowncast,
        prohibited: true,
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Requires a return type assignable to at least one value in [typeNames].
  HeimdallRule<HeimdallMember> haveReturnTypeAssignableToAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(
          (value) => _memberShouldHaveReturnTypeAssignableTo(
            value,
            allowDynamicDowncast: allowDynamicDowncast,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have return type assignable to any of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires a return type assignable to every value in [typeNames].
  HeimdallRule<HeimdallMember> haveReturnTypeAssignableToAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(
          (value) => _memberShouldHaveReturnTypeAssignableTo(
            value,
            allowDynamicDowncast: allowDynamicDowncast,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have return type assignable to all of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires a return type assignable to none of [typeNames].
  HeimdallRule<HeimdallMember> haveReturnTypeAssignableToNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(
          (value) => _memberShouldHaveReturnTypeAssignableTo(
            value,
            allowDynamicDowncast: allowDynamicDowncast,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have return type assignable to none of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberHasReturnTypeAssignableTo(
  String typeName, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
  bool allowDynamicDowncast = true,
}) {
  return HeimdallPredicate(
    'have return type assignable to $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.signatureAssignableTo(
      project,
      typeName,
      field: false,
      resolution: resolution,
      fromPackage: fromPackage,
      allowDynamicDowncast: allowDynamicDowncast,
    ),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldHaveReturnTypeAssignableTo(
  String typeName, {
  required bool allowDynamicDowncast,
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
  bool prohibited = false,
}) => memberPredicateCondition(
  _memberHasReturnTypeAssignableTo(typeName, allowDynamicDowncast: allowDynamicDowncast, resolution: resolution, fromPackage: fromPackage),
  prohibited: prohibited,
);
