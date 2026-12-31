import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_declared_type_name_rule_helpers.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for field declared type-name prefix rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberHaveDeclaredTypeNameStartingWithPredicateRules on MemberPredicateBuilder {
  /// Selects fields whose declared type name starts with [prefix].
  MemberPredicateBuilder haveDeclaredFieldTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      memberDeclaredTypeNamePredicate(
        'have declared type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
        (typeName) => typeName.startsWith(prefix),
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Selects members that do not satisfy `haveDeclaredFieldTypeNameStartingWith`.
  MemberPredicateBuilder notHaveDeclaredFieldTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      memberDoesNotHaveDeclaredTypeNamePredicate(
        'have declared type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
        (typeName) => typeName.startsWith(prefix),
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Selects fields whose declared type name starts with any value in [prefixes].
  MemberPredicateBuilder haveDeclaredFieldTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map(
          (prefix) => memberDeclaredTypeNamePredicate(
            'have declared type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
            (typeName) => typeName.startsWith(prefix),
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have declared type name starting with any of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects fields whose declared type name starts with every value in [prefixes].
  MemberPredicateBuilder haveDeclaredFieldTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map(
          (prefix) => memberDeclaredTypeNamePredicate(
            'have declared type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
            (typeName) => typeName.startsWith(prefix),
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have declared type name starting with all of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects fields whose declared type name starts with none of [prefixes].
  MemberPredicateBuilder haveDeclaredFieldTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map(
          (prefix) => memberDeclaredTypeNamePredicate(
            'have declared type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
            (typeName) => typeName.startsWith(prefix),
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have declared type name starting with none of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for field declared type-name prefix rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberHaveDeclaredTypeNameStartingWithShouldRules on MemberShouldBuilder {
  /// Requires fields to have a declared type name starting with [prefix].
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      memberDeclaredTypeNameCondition(
        'have declared type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
        (typeName) => typeName.startsWith(prefix),
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Requires members not to satisfy `haveDeclaredFieldTypeNameStartingWith`.
  HeimdallRule<HeimdallMember> notHaveDeclaredFieldTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      memberMustNotHaveDeclaredTypeNameCondition(
        'have declared type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
        (typeName) => typeName.startsWith(prefix),
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Requires fields to have a declared type name starting with any value in [prefixes].
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(
          (prefix) => memberDeclaredTypeNameCondition(
            'have declared type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
            (typeName) => typeName.startsWith(prefix),
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have declared type name starting with any of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires fields to have a declared type name starting with every value in [prefixes].
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(
          (prefix) => memberDeclaredTypeNameCondition(
            'have declared type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
            (typeName) => typeName.startsWith(prefix),
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have declared type name starting with all of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires fields to have a declared type name starting with none of [prefixes].
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(
          (prefix) => memberDeclaredTypeNameCondition(
            'have declared type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
            (typeName) => typeName.startsWith(prefix),
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have declared type name starting with none of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}
