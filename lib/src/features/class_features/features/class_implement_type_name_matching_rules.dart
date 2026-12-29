import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for implemented type regex rules.
extension ClassImplementTypeNameMatchingPredicateRules on ClassPredicateBuilder {
  /// Selects classes that implement a type whose name matches [pattern].
  ClassPredicateBuilder implementTypeNameMatching(RegExp pattern) {
    return satisfy(classImplementsTypeNameMatching(pattern));
  }

  /// Selects classes that do not implement a type whose name matches [pattern].
  ClassPredicateBuilder notImplementTypeNameMatching(RegExp pattern) {
    return satisfy(negativeTypePredicate('not implement type name matching ${pattern.displayPattern}', classImplementsTypeNameMatching(pattern)));
  }

  /// Selects classes that implement a type name matching at least one regex in [patterns].
  ClassPredicateBuilder implementTypeNameMatchingAnyOf(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        patternList.map(classImplementsTypeNameMatching),
        description: 'implement type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects classes that implement types matching every regex in [patterns].
  ClassPredicateBuilder implementTypeNameMatchingAllOf(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        patternList.map(classImplementsTypeNameMatching),
        description: 'implement types matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects classes that implement no type name matching [patterns].
  ClassPredicateBuilder implementTypeNameMatchingNoneOf(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        patternList.map(classImplementsTypeNameMatching),
        description: 'implement type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for implemented type regex rules.
extension ClassImplementTypeNameMatchingShouldRules on ClassShouldBuilder {
  /// Requires matching classes to implement a type whose type matches [pattern].
  HeimdallRule<HeimdallDeclaration> implementTypeNameMatching(RegExp pattern) {
    return satisfy(_classShouldImplementTypeNameMatching(pattern));
  }

  /// Requires matching classes to not implement a type whose name matches [pattern].
  HeimdallRule<HeimdallDeclaration> notImplementTypeNameMatching(RegExp pattern) {
    return satisfy(_classShouldImplementTypeNameMatching(pattern, negated: true));
  }

  /// Requires matching classes to implement a type name matching at least one regex in [patterns].
  HeimdallRule<HeimdallDeclaration> implementTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        patternList.map(_classShouldImplementTypeNameMatching),
        description: 'implement type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires matching classes to implement types matching every regex in [patterns].
  HeimdallRule<HeimdallDeclaration> implementTypeNameMatchingAllOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        patternList.map(_classShouldImplementTypeNameMatching),
        description: 'implement type name matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires matching classes to implement no type name matching [patterns].
  HeimdallRule<HeimdallDeclaration> implementTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        patternList.map(_classShouldImplementTypeNameMatching),
        description: 'implement type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldImplementTypeNameMatching(RegExp pattern, {bool negated = false}) => classTypeCondition(
  classImplementsTypeNameMatching(pattern),
  failureRequirement: 'implement a type name matching ${pattern.displayPattern}',
  matchDescription: 'implements a type name matching ${pattern.displayPattern}',
  negated: negated,
);
