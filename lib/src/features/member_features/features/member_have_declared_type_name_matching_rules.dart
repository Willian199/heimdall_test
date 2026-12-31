import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_declared_type_name_rule_helpers.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for field declared type-name pattern rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberHaveDeclaredTypeNameMatchingPredicateRules on MemberPredicateBuilder {
  /// Selects fields whose declared type name matches [pattern].
  MemberPredicateBuilder haveDeclaredFieldTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      memberDeclaredTypeNamePredicate(
        'have declared type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
        (typeName) => pattern.hasMatch(typeName),
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Selects members that do not satisfy `haveDeclaredFieldTypeNameMatching`.
  MemberPredicateBuilder notHaveDeclaredFieldTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      memberDoesNotHaveDeclaredTypeNamePredicate(
        'have declared type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
        (typeName) => pattern.hasMatch(typeName),
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Selects fields whose declared type name matches any value in [patterns].
  MemberPredicateBuilder haveDeclaredFieldTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map(
          (pattern) => memberDeclaredTypeNamePredicate(
            'have declared type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
            (typeName) => pattern.hasMatch(typeName),
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have declared type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects fields whose declared type name matches every value in [patterns].
  MemberPredicateBuilder haveDeclaredFieldTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map(
          (pattern) => memberDeclaredTypeNamePredicate(
            'have declared type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
            (typeName) => pattern.hasMatch(typeName),
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have declared type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects fields whose declared type name matches none of [patterns].
  MemberPredicateBuilder haveDeclaredFieldTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map(
          (pattern) => memberDeclaredTypeNamePredicate(
            'have declared type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
            (typeName) => pattern.hasMatch(typeName),
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have declared type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

/// Condition-side DSL for field declared type-name pattern rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberHaveDeclaredTypeNameMatchingShouldRules on MemberShouldBuilder {
  /// Requires fields to have a declared type name matching [pattern].
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      memberDeclaredTypeNameCondition(
        'have declared type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
        (typeName) => pattern.hasMatch(typeName),
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Requires members not to satisfy `haveDeclaredFieldTypeNameMatching`.
  HeimdallRule<HeimdallMember> notHaveDeclaredFieldTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      memberMustNotHaveDeclaredTypeNameCondition(
        'have declared type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
        (typeName) => pattern.hasMatch(typeName),
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Requires fields to have a declared type name matching any value in [patterns].
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(
          (pattern) => memberDeclaredTypeNameCondition(
            'have declared type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
            (typeName) => pattern.hasMatch(typeName),
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have declared type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires fields to have a declared type name matching every value in [patterns].
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(
          (pattern) => memberDeclaredTypeNameCondition(
            'have declared type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
            (typeName) => pattern.hasMatch(typeName),
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have declared type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires fields to have a declared type name matching none of [patterns].
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(
          (pattern) => memberDeclaredTypeNameCondition(
            'have declared type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
            (typeName) => pattern.hasMatch(typeName),
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have declared type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}
