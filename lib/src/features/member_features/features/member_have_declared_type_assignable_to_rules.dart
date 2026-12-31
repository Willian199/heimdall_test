import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_declared_type_name_rule_helpers.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Dynamic values permit checked downcasts by default. Set
/// allowDynamicDowncast: false to require static compatibility instead.
/// Predicate-side DSL for field declared type assignability rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberHaveDeclaredTypeAssignableToPredicateRules on MemberPredicateBuilder {
  /// Selects fields whose declared type is assignable to [typeName].
  MemberPredicateBuilder haveDeclaredFieldTypeAssignableTo(
    String typeName, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    return satisfy(
      _memberDeclaredTypeAssignableTo(typeName, allowDynamicDowncast: allowDynamicDowncast, resolution: resolution, fromPackage: fromPackage),
    );
  }

  /// Selects members that do not satisfy `haveDeclaredFieldTypeAssignableTo`.
  MemberPredicateBuilder notHaveDeclaredFieldTypeAssignableTo(
    String typeName, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    return satisfy(
      _memberDeclaredTypeNotAssignableTo(typeName, allowDynamicDowncast: allowDynamicDowncast, resolution: resolution, fromPackage: fromPackage),
    );
  }

  /// Selects fields whose declared type is assignable to at least one value in [typeNames].
  MemberPredicateBuilder haveDeclaredFieldTypeAssignableToAnyOf(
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
              _memberDeclaredTypeAssignableTo(value, allowDynamicDowncast: allowDynamicDowncast, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have declared type assignable to any of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects fields whose declared type is assignable to every value in [typeNames].
  MemberPredicateBuilder haveDeclaredFieldTypeAssignableToAllOf(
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
              _memberDeclaredTypeAssignableTo(value, allowDynamicDowncast: allowDynamicDowncast, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have declared type assignable to all of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects fields whose declared type is assignable to none of [typeNames].
  MemberPredicateBuilder haveDeclaredFieldTypeAssignableToNoneOf(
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
              _memberDeclaredTypeAssignableTo(value, allowDynamicDowncast: allowDynamicDowncast, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have declared type assignable to none of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for field declared type assignability rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberHaveDeclaredTypeAssignableToShouldRules on MemberShouldBuilder {
  /// Requires fields to have a declared type assignable to [typeName].
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeAssignableTo(
    String typeName, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    return satisfy(
      _memberShouldHaveDeclaredTypeAssignableTo(
        typeName,
        allowDynamicDowncast: allowDynamicDowncast,
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Requires members not to satisfy `haveDeclaredFieldTypeAssignableTo`.
  HeimdallRule<HeimdallMember> notHaveDeclaredFieldTypeAssignableTo(
    String typeName, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    return satisfy(
      _memberShouldNotHaveDeclaredTypeAssignableTo(
        typeName,
        allowDynamicDowncast: allowDynamicDowncast,
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Requires fields to have a declared type assignable to at least one value in [typeNames].
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeAssignableToAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(
          (value) => _memberShouldHaveDeclaredTypeAssignableTo(
            value,
            allowDynamicDowncast: allowDynamicDowncast,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have declared type assignable to any of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires fields to have a declared type assignable to every value in [typeNames].
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeAssignableToAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(
          (value) => _memberShouldHaveDeclaredTypeAssignableTo(
            value,
            allowDynamicDowncast: allowDynamicDowncast,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have declared type assignable to all of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires fields to have a declared type assignable to none of [typeNames].
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeAssignableToNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
    bool allowDynamicDowncast = true,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(
          (value) => _memberShouldHaveDeclaredTypeAssignableTo(
            value,
            allowDynamicDowncast: allowDynamicDowncast,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have declared type assignable to none of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberDeclaredTypeAssignableTo(
  String typeName, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
  bool allowDynamicDowncast = true,
}) {
  return HeimdallPredicate(
    'have declared type assignable to $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => memberDeclaredTypeIsAssignableTo(
      item,
      typeName,
      project,
      allowDynamicDowncast: allowDynamicDowncast,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );
}

HeimdallPredicate<HeimdallMember> _memberDeclaredTypeNotAssignableTo(
  String typeName, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
  bool allowDynamicDowncast = true,
}) {
  return HeimdallPredicate(
    'not have declared type assignable to $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => !memberDeclaredTypeIsAssignableTo(
      item,
      typeName,
      project,
      allowDynamicDowncast: allowDynamicDowncast,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldHaveDeclaredTypeAssignableTo(
  String typeName, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
  bool allowDynamicDowncast = true,
}) {
  return memberCondition(
    'have declared type assignable to $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => memberDeclaredTypeIsAssignableTo(
      item,
      typeName,
      project,
      allowDynamicDowncast: allowDynamicDowncast,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldNotHaveDeclaredTypeAssignableTo(
  String typeName, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
  bool allowDynamicDowncast = true,
}) {
  return prohibitedMemberCondition(
    'have declared type assignable to $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => memberDeclaredTypeIsAssignableTo(
      item,
      typeName,
      project,
      allowDynamicDowncast: allowDynamicDowncast,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );
}
