import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_declared_type_name_rule_helpers.dart';
import 'package:heimdall_test/src/mapper/model/heimdall_member.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';
import 'package:heimdall_test/src/util/extension/reg_exp_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for field declared type-name pattern rules.
extension MemberHaveDeclaredTypeNameMatchingPredicateRules on MemberPredicateBuilder {
  /// Selects fields whose declared type name matches [pattern].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder haveDeclaredFieldTypeNameMatching(RegExp pattern, {bool strictNullability = false}) {
    return satisfy(
      memberDeclaredTypeNamePredicate(
        'have declared type name matching ${pattern.displayPattern}',
        (typeName) => pattern.hasMatch(typeName.forTypeNameComparison(strictNullability: strictNullability)),
      ),
    );
  }

  /// Selects members that do not satisfy `haveDeclaredFieldTypeNameMatching`.
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder notHaveDeclaredFieldTypeNameMatching(RegExp pattern, {bool strictNullability = false}) {
    return satisfy(
      memberDoesNotHaveDeclaredTypeNamePredicate(
        'have declared type name matching ${pattern.displayPattern}',
        (typeName) => pattern.hasMatch(typeName.forTypeNameComparison(strictNullability: strictNullability)),
      ),
    );
  }

  /// Selects fields whose declared type name matches any value in [patterns].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder haveDeclaredFieldTypeNameMatchingAnyOf(Iterable<RegExp> patterns, {bool strictNullability = false}) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map(
          (pattern) => memberDeclaredTypeNamePredicate(
            'have declared type name matching ${pattern.displayPattern}',
            (typeName) => pattern.hasMatch(typeName.forTypeNameComparison(strictNullability: strictNullability)),
          ),
        ),
        description: 'have declared type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects fields whose declared type name matches every value in [patterns].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder haveDeclaredFieldTypeNameMatchingAllOf(Iterable<RegExp> patterns, {bool strictNullability = false}) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map(
          (pattern) => memberDeclaredTypeNamePredicate(
            'have declared type name matching ${pattern.displayPattern}',
            (typeName) => pattern.hasMatch(typeName.forTypeNameComparison(strictNullability: strictNullability)),
          ),
        ),
        description: 'have declared type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects fields whose declared type name matches none of [patterns].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder haveDeclaredFieldTypeNameMatchingNoneOf(Iterable<RegExp> patterns, {bool strictNullability = false}) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map(
          (pattern) => memberDeclaredTypeNamePredicate(
            'have declared type name matching ${pattern.displayPattern}',
            (typeName) => pattern.hasMatch(typeName.forTypeNameComparison(strictNullability: strictNullability)),
          ),
        ),
        description: 'have declared type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for field declared type-name pattern rules.
extension MemberHaveDeclaredTypeNameMatchingShouldRules on MemberShouldBuilder {
  /// Requires fields to have a declared type name matching [pattern].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameMatching(RegExp pattern, {bool strictNullability = false}) {
    return satisfy(
      memberDeclaredTypeNameCondition(
        'have declared type name matching ${pattern.displayPattern}',
        (typeName) => pattern.hasMatch(typeName.forTypeNameComparison(strictNullability: strictNullability)),
      ),
    );
  }

  /// Requires members not to satisfy `haveDeclaredFieldTypeNameMatching`.
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> notHaveDeclaredFieldTypeNameMatching(RegExp pattern, {bool strictNullability = false}) {
    return satisfy(
      memberMustNotHaveDeclaredTypeNameCondition(
        'have declared type name matching ${pattern.displayPattern}',
        (typeName) => pattern.hasMatch(typeName.forTypeNameComparison(strictNullability: strictNullability)),
      ),
    );
  }

  /// Requires fields to have a declared type name matching any value in [patterns].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameMatchingAnyOf(Iterable<RegExp> patterns, {bool strictNullability = false}) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(
          (pattern) => memberDeclaredTypeNameCondition(
            'have declared type name matching ${pattern.displayPattern}',
            (typeName) => pattern.hasMatch(typeName.forTypeNameComparison(strictNullability: strictNullability)),
          ),
        ),
        description: 'have declared type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires fields to have a declared type name matching every value in [patterns].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameMatchingAllOf(Iterable<RegExp> patterns, {bool strictNullability = false}) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(
          (pattern) => memberDeclaredTypeNameCondition(
            'have declared type name matching ${pattern.displayPattern}',
            (typeName) => pattern.hasMatch(typeName.forTypeNameComparison(strictNullability: strictNullability)),
          ),
        ),
        description: 'have declared type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires fields to have a declared type name matching none of [patterns].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameMatchingNoneOf(Iterable<RegExp> patterns, {bool strictNullability = false}) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(
          (pattern) => memberDeclaredTypeNameCondition(
            'have declared type name matching ${pattern.displayPattern}',
            (typeName) => pattern.hasMatch(typeName.forTypeNameComparison(strictNullability: strictNullability)),
          ),
        ),
        description: 'have declared type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}
