import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_declared_type_name_rule_helpers.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for field declared type-name suffix rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberHaveDeclaredTypeNameEndingWithPredicateRules on MemberPredicateBuilder {
  /// Selects fields whose declared type name ends with [suffix].
  MemberPredicateBuilder haveDeclaredFieldTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      memberDeclaredTypeNamePredicate(
        'have declared type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
        (typeName) => typeName.endsWith(suffix),
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Selects members that do not satisfy `haveDeclaredFieldTypeNameEndingWith`.
  MemberPredicateBuilder notHaveDeclaredFieldTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      memberDoesNotHaveDeclaredTypeNamePredicate(
        'have declared type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
        (typeName) => typeName.endsWith(suffix),
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Selects fields whose declared type name ends with any value in [suffixes].
  MemberPredicateBuilder haveDeclaredFieldTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map(
          (suffix) => memberDeclaredTypeNamePredicate(
            'have declared type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
            (typeName) => typeName.endsWith(suffix),
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have declared type name ending with any of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects fields whose declared type name ends with every value in [suffixes].
  MemberPredicateBuilder haveDeclaredFieldTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map(
          (suffix) => memberDeclaredTypeNamePredicate(
            'have declared type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
            (typeName) => typeName.endsWith(suffix),
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have declared type name ending with all of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects fields whose declared type name ends with none of [suffixes].
  MemberPredicateBuilder haveDeclaredFieldTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map(
          (suffix) => memberDeclaredTypeNamePredicate(
            'have declared type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
            (typeName) => typeName.endsWith(suffix),
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have declared type name ending with none of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for field declared type-name suffix rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberHaveDeclaredTypeNameEndingWithShouldRules on MemberShouldBuilder {
  /// Requires fields to have a declared type name ending with [suffix].
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      memberDeclaredTypeNameCondition(
        'have declared type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
        (typeName) => typeName.endsWith(suffix),
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Requires members not to satisfy `haveDeclaredFieldTypeNameEndingWith`.
  HeimdallRule<HeimdallMember> notHaveDeclaredFieldTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      memberMustNotHaveDeclaredTypeNameCondition(
        'have declared type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
        (typeName) => typeName.endsWith(suffix),
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    );
  }

  /// Requires fields to have a declared type name ending with any value in [suffixes].
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(
          (suffix) => memberDeclaredTypeNameCondition(
            'have declared type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
            (typeName) => typeName.endsWith(suffix),
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have declared type name ending with any of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires fields to have a declared type name ending with every value in [suffixes].
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(
          (suffix) => memberDeclaredTypeNameCondition(
            'have declared type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
            (typeName) => typeName.endsWith(suffix),
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have declared type name ending with all of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires fields to have a declared type name ending with none of [suffixes].
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(
          (suffix) => memberDeclaredTypeNameCondition(
            'have declared type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
            (typeName) => typeName.endsWith(suffix),
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
        description: 'have declared type name ending with none of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}
