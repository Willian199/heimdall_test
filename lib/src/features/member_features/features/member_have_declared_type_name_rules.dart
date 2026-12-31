import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_declared_type_name_rule_helpers.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for field declared type-name rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberHaveDeclaredTypeNamePredicateRules on MemberPredicateBuilder {
  /// Selects fields whose declared type name equals [typeName].
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder haveDeclaredFieldTypeName(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(
      memberDeclaredTypeNamePredicate(
        'have declared type name $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
        (actual) => actual.matchesTypeName(typeName),
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Selects members that do not satisfy `haveDeclaredFieldTypeName`.
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder notHaveDeclaredFieldTypeName(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(
      memberDoesNotHaveDeclaredTypeNamePredicate(
        'have declared type name $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
        (actual) => actual.matchesTypeName(typeName),
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Selects fields whose declared type name equals at least one value in [typeNames].
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder haveDeclaredFieldTypeNameEqualToAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map(
          (typeName) => memberDeclaredTypeNamePredicate(
            'have declared type name $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
            (actual) => actual.matchesTypeName(typeName),
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have any declared type name ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects fields whose declared type name equals every value in [typeNames].
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder haveDeclaredFieldTypeNameEqualToAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map(
          (typeName) => memberDeclaredTypeNamePredicate(
            'have declared type name $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
            (actual) => actual.matchesTypeName(typeName),
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have all declared type names ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects fields whose declared type name equals none of [typeNames].
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder haveDeclaredFieldTypeNameEqualToNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map(
          (typeName) => memberDeclaredTypeNamePredicate(
            'have declared type name $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
            (actual) => actual.matchesTypeName(typeName),
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have no declared type names ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for field declared type-name rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberHaveDeclaredTypeNameShouldRules on MemberShouldBuilder {
  /// Requires fields to have a declared type name equal to [typeName].
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeName(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(
      memberDeclaredTypeNameCondition(
        'have declared type name $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
        (actual) => actual.matchesTypeName(typeName),
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Requires members not to satisfy `haveDeclaredFieldTypeName`.
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> notHaveDeclaredFieldTypeName(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(
      memberMustNotHaveDeclaredTypeNameCondition(
        'have declared type name $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
        (actual) => actual.matchesTypeName(typeName),
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Requires fields to have a declared type name equal to at least one value in [typeNames].
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameEqualToAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(
          (typeName) => memberDeclaredTypeNameCondition(
            'have declared type name $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
            (actual) => actual.matchesTypeName(typeName),
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have any declared type name ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires fields to have a declared type name equal to every value in [typeNames].
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameEqualToAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(
          (typeName) => memberDeclaredTypeNameCondition(
            'have declared type name $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
            (actual) => actual.matchesTypeName(typeName),
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have all declared type names ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires fields to have a declared type name equal to none of [typeNames].
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameEqualToNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final valueList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(
          (typeName) => memberDeclaredTypeNameCondition(
            'have declared type name $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
            (actual) => actual.matchesTypeName(typeName),
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have no declared type names ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}
