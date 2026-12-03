import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_declared_type_name_rule_helpers.dart';
import 'package:heimdall_test/src/mapper/model/heimdall_member.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for field declared type-name suffix rules.
extension MemberHaveDeclaredTypeNameEndingWithPredicateRules on MemberPredicateBuilder {
  /// Selects fields whose declared type name ends with [suffix].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder haveDeclaredFieldTypeNameEndingWith(String suffix, {bool strictNullability = false}) {
    return satisfy(
      memberDeclaredTypeNamePredicate(
        'have declared type name ending with $suffix',
        (typeName) => typeName
            .forTypeNameComparison(strictNullability: strictNullability)
            .endsWith(suffix.forTypeNameComparison(strictNullability: strictNullability)),
      ),
    );
  }

  /// Selects members that do not satisfy `haveDeclaredFieldTypeNameEndingWith`.
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder notHaveDeclaredFieldTypeNameEndingWith(String suffix, {bool strictNullability = false}) {
    return satisfy(
      memberDoesNotHaveDeclaredTypeNamePredicate(
        'have declared type name ending with $suffix',
        (typeName) => typeName
            .forTypeNameComparison(strictNullability: strictNullability)
            .endsWith(suffix.forTypeNameComparison(strictNullability: strictNullability)),
      ),
    );
  }

  /// Selects fields whose declared type name ends with any value in [suffixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder haveDeclaredFieldTypeNameEndingWithAnyOf(Iterable<String> suffixes, {bool strictNullability = false}) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map(
          (suffix) => memberDeclaredTypeNamePredicate(
            'have declared type name ending with $suffix',
            (typeName) => typeName
                .forTypeNameComparison(strictNullability: strictNullability)
                .endsWith(suffix.forTypeNameComparison(strictNullability: strictNullability)),
          ),
        ),
        description: 'have declared type name ending with any of ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects fields whose declared type name ends with every value in [suffixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder haveDeclaredFieldTypeNameEndingWithAllOf(Iterable<String> suffixes, {bool strictNullability = false}) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map(
          (suffix) => memberDeclaredTypeNamePredicate(
            'have declared type name ending with $suffix',
            (typeName) => typeName
                .forTypeNameComparison(strictNullability: strictNullability)
                .endsWith(suffix.forTypeNameComparison(strictNullability: strictNullability)),
          ),
        ),
        description: 'have declared type name ending with all of ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects fields whose declared type name ends with none of [suffixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder haveDeclaredFieldTypeNameEndingWithNoneOf(Iterable<String> suffixes, {bool strictNullability = false}) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map(
          (suffix) => memberDeclaredTypeNamePredicate(
            'have declared type name ending with $suffix',
            (typeName) => typeName
                .forTypeNameComparison(strictNullability: strictNullability)
                .endsWith(suffix.forTypeNameComparison(strictNullability: strictNullability)),
          ),
        ),
        description: 'have declared type name ending with none of ${valueList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for field declared type-name suffix rules.
extension MemberHaveDeclaredTypeNameEndingWithShouldRules on MemberShouldBuilder {
  /// Requires fields to have a declared type name ending with [suffix].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameEndingWith(String suffix, {bool strictNullability = false}) {
    return satisfy(
      memberDeclaredTypeNameCondition(
        'have declared type name ending with $suffix',
        (typeName) => typeName
            .forTypeNameComparison(strictNullability: strictNullability)
            .endsWith(suffix.forTypeNameComparison(strictNullability: strictNullability)),
      ),
    );
  }

  /// Requires members not to satisfy `haveDeclaredFieldTypeNameEndingWith`.
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> notHaveDeclaredFieldTypeNameEndingWith(String suffix, {bool strictNullability = false}) {
    return satisfy(
      memberMustNotHaveDeclaredTypeNameCondition(
        'have declared type name ending with $suffix',
        (typeName) => typeName
            .forTypeNameComparison(strictNullability: strictNullability)
            .endsWith(suffix.forTypeNameComparison(strictNullability: strictNullability)),
      ),
    );
  }

  /// Requires fields to have a declared type name ending with any value in [suffixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameEndingWithAnyOf(Iterable<String> suffixes, {bool strictNullability = false}) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(
          (suffix) => memberDeclaredTypeNameCondition(
            'have declared type name ending with $suffix',
            (typeName) => typeName
                .forTypeNameComparison(strictNullability: strictNullability)
                .endsWith(suffix.forTypeNameComparison(strictNullability: strictNullability)),
          ),
        ),
        description: 'have declared type name ending with any of ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires fields to have a declared type name ending with every value in [suffixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameEndingWithAllOf(Iterable<String> suffixes, {bool strictNullability = false}) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(
          (suffix) => memberDeclaredTypeNameCondition(
            'have declared type name ending with $suffix',
            (typeName) => typeName
                .forTypeNameComparison(strictNullability: strictNullability)
                .endsWith(suffix.forTypeNameComparison(strictNullability: strictNullability)),
          ),
        ),
        description: 'have declared type name ending with all of ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires fields to have a declared type name ending with none of [suffixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameEndingWithNoneOf(Iterable<String> suffixes, {bool strictNullability = false}) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(
          (suffix) => memberDeclaredTypeNameCondition(
            'have declared type name ending with $suffix',
            (typeName) => typeName
                .forTypeNameComparison(strictNullability: strictNullability)
                .endsWith(suffix.forTypeNameComparison(strictNullability: strictNullability)),
          ),
        ),
        description: 'have declared type name ending with none of ${valueList.join(', ')}',
      ),
    );
  }
}
