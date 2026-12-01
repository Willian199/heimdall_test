import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_declared_type_name_rule_helpers.dart';
import 'package:heimdall_test/src/mapper/model/heimdall_member.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for field declared type-name prefix rules.
extension MemberHaveDeclaredTypeNameStartingWithPredicateRules on MemberPredicateBuilder {
  /// Selects fields whose declared type name starts with [prefix].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder haveDeclaredFieldTypeNameStartingWith(String prefix, {bool strictNullability = false}) {
    return satisfy(
      memberDeclaredTypeNamePredicate(
        'have declared type name starting with $prefix',
        (typeName) => typeName
            .forTypeNameComparison(strictNullability: strictNullability)
            .startsWith(prefix.forTypeNameComparison(strictNullability: strictNullability)),
      ),
    );
  }

  /// Selects members that do not satisfy `haveDeclaredFieldTypeNameStartingWith`.
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder notHaveDeclaredFieldTypeNameStartingWith(String prefix, {bool strictNullability = false}) {
    return satisfy(
      memberDoesNotHaveDeclaredTypeNamePredicate(
        'have declared type name starting with $prefix',
        (typeName) => typeName
            .forTypeNameComparison(strictNullability: strictNullability)
            .startsWith(prefix.forTypeNameComparison(strictNullability: strictNullability)),
      ),
    );
  }

  /// Selects fields whose declared type name starts with any value in [prefixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder haveDeclaredFieldTypeNameStartingWithAnyOf(Iterable<String> prefixes, {bool strictNullability = false}) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map(
          (prefix) => memberDeclaredTypeNamePredicate(
            'have declared type name starting with $prefix',
            (typeName) => typeName
                .forTypeNameComparison(strictNullability: strictNullability)
                .startsWith(prefix.forTypeNameComparison(strictNullability: strictNullability)),
          ),
        ),
        description: 'have declared type name starting with any of ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects fields whose declared type name starts with every value in [prefixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder haveDeclaredFieldTypeNameStartingWithAllOf(Iterable<String> prefixes, {bool strictNullability = false}) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map(
          (prefix) => memberDeclaredTypeNamePredicate(
            'have declared type name starting with $prefix',
            (typeName) => typeName
                .forTypeNameComparison(strictNullability: strictNullability)
                .startsWith(prefix.forTypeNameComparison(strictNullability: strictNullability)),
          ),
        ),
        description: 'have declared type name starting with all of ${valueList.join(', ')}',
      ),
    );
  }

  /// Selects fields whose declared type name starts with none of [prefixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  MemberPredicateBuilder haveDeclaredFieldTypeNameStartingWithNoneOf(Iterable<String> prefixes, {bool strictNullability = false}) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map(
          (prefix) => memberDeclaredTypeNamePredicate(
            'have declared type name starting with $prefix',
            (typeName) => typeName
                .forTypeNameComparison(strictNullability: strictNullability)
                .startsWith(prefix.forTypeNameComparison(strictNullability: strictNullability)),
          ),
        ),
        description: 'have declared type name starting with none of ${valueList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for field declared type-name prefix rules.
extension MemberHaveDeclaredTypeNameStartingWithShouldRules on MemberShouldBuilder {
  /// Requires fields to have a declared type name starting with [prefix].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameStartingWith(String prefix, {bool strictNullability = false}) {
    return satisfy(
      memberDeclaredTypeNameCondition(
        'have declared type name starting with $prefix',
        (typeName) => typeName
            .forTypeNameComparison(strictNullability: strictNullability)
            .startsWith(prefix.forTypeNameComparison(strictNullability: strictNullability)),
      ),
    );
  }

  /// Requires members not to satisfy `haveDeclaredFieldTypeNameStartingWith`.
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> notHaveDeclaredFieldTypeNameStartingWith(String prefix, {bool strictNullability = false}) {
    return satisfy(
      memberMustNotHaveDeclaredTypeNameCondition(
        'have declared type name starting with $prefix',
        (typeName) => typeName
            .forTypeNameComparison(strictNullability: strictNullability)
            .startsWith(prefix.forTypeNameComparison(strictNullability: strictNullability)),
      ),
    );
  }

  /// Requires fields to have a declared type name starting with any value in [prefixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameStartingWithAnyOf(Iterable<String> prefixes, {bool strictNullability = false}) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(
          (prefix) => memberDeclaredTypeNameCondition(
            'have declared type name starting with $prefix',
            (typeName) => typeName
                .forTypeNameComparison(strictNullability: strictNullability)
                .startsWith(prefix.forTypeNameComparison(strictNullability: strictNullability)),
          ),
        ),
        description: 'have declared type name starting with any of ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires fields to have a declared type name starting with every value in [prefixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameStartingWithAllOf(Iterable<String> prefixes, {bool strictNullability = false}) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(
          (prefix) => memberDeclaredTypeNameCondition(
            'have declared type name starting with $prefix',
            (typeName) => typeName
                .forTypeNameComparison(strictNullability: strictNullability)
                .startsWith(prefix.forTypeNameComparison(strictNullability: strictNullability)),
          ),
        ),
        description: 'have declared type name starting with all of ${valueList.join(', ')}',
      ),
    );
  }

  /// Requires fields to have a declared type name starting with none of [prefixes].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  HeimdallRule<HeimdallMember> haveDeclaredFieldTypeNameStartingWithNoneOf(Iterable<String> prefixes, {bool strictNullability = false}) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(
          (prefix) => memberDeclaredTypeNameCondition(
            'have declared type name starting with $prefix',
            (typeName) => typeName
                .forTypeNameComparison(strictNullability: strictNullability)
                .startsWith(prefix.forTypeNameComparison(strictNullability: strictNullability)),
          ),
        ),
        description: 'have declared type name starting with none of ${valueList.join(', ')}',
      ),
    );
  }
}
