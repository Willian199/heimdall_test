import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for mixin type regex rules.
extension ClassMixinTypeNameMatchingPredicateRules on ClassPredicateBuilder {
  /// Selects classes that mix in a type whose name matches [pattern].
  ClassPredicateBuilder applyMixinTypeNameMatching(RegExp pattern) {
    return satisfy(classMixesInTypeNameMatching(pattern));
  }

  /// Selects classes that do not mix in a type whose name matches [pattern].
  ClassPredicateBuilder notApplyMixinTypeNameMatching(RegExp pattern) {
    return satisfy(
      negativeTypePredicate('not apply a mixin with type name matching ${pattern.displayPattern}', classMixesInTypeNameMatching(pattern)),
    );
  }

  /// Selects classes that mix in a type name matching at least one regex in [patterns].
  ClassPredicateBuilder applyMixinTypeNameMatchingAnyOf(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        patternList.map(classMixesInTypeNameMatching),
        description: 'apply a mixin with type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects classes that mix in types matching every regex in [patterns].
  ClassPredicateBuilder applyMixinTypeNameMatchingAllOf(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        patternList.map(classMixesInTypeNameMatching),
        description: 'mixin types matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects classes that mix in no type name matching [patterns].
  ClassPredicateBuilder applyMixinTypeNameMatchingNoneOf(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        patternList.map(classMixesInTypeNameMatching),
        description: 'apply a mixin with type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for mixin type regex rules.
extension ClassMixinTypeNameMatchingShouldRules on ClassShouldBuilder {
  /// Requires matching classes to mix in a type whose name matches [pattern].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameMatching(RegExp pattern) {
    return satisfy(_classShouldMixinTypeNameMatching(pattern));
  }

  /// Requires matching classes to not mix in a type whose name matches [pattern].
  HeimdallRule<HeimdallDeclaration> notApplyMixinTypeNameMatching(RegExp pattern) {
    return satisfy(_classShouldMixinTypeNameMatching(pattern, negated: true));
  }

  /// Requires matching classes to mix in a type name matching at least one regex in [patterns].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        patternList.map(_classShouldMixinTypeNameMatching),
        description: 'apply a mixin with type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires matching classes to mix in types matching every regex in [patterns].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameMatchingAllOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        patternList.map(_classShouldMixinTypeNameMatching),
        description: 'mixin types matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires matching classes to mix in no type name matching [patterns].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        patternList.map(_classShouldMixinTypeNameMatching),
        description: 'apply a mixin with type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldMixinTypeNameMatching(RegExp pattern, {bool negated = false}) => classTypeCondition(
  classMixesInTypeNameMatching(pattern),
  matchDescription: 'applies a mixin with type name matching ${pattern.displayPattern}',
  negated: negated,
);
