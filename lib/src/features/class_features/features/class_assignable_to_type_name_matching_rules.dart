import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for assignability type name regex rules.
extension ClassAssignableToTypeNameMatchingPredicateRules on ClassPredicateBuilder {
  /// Selects declarations assignable to a type whose name matches [pattern].
  ClassPredicateBuilder areAssignableToTypeNameMatching(RegExp pattern) {
    return satisfy(classAssignableToTypeNameMatching(pattern));
  }

  /// Selects declarations not assignable to a type whose name matches [pattern].
  ClassPredicateBuilder areNotAssignableToTypeNameMatching(RegExp pattern) {
    return satisfy(
      negativeTypePredicate('are not assignable to type name matching ${pattern.displayPattern}', classAssignableToTypeNameMatching(pattern)),
    );
  }

  /// Selects declarations assignable to a type name matching at least one regex in [patterns].
  ClassPredicateBuilder areAssignableToTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        patternList.map(classAssignableToTypeNameMatching),
        description: 'are assignable to type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects declarations assignable to type names matching every regex in [patterns].
  ClassPredicateBuilder areAssignableToTypeNameMatchingAllOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        patternList.map(classAssignableToTypeNameMatching),
        description: 'are assignable to type names matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects declarations assignable to no type name matching [patterns].
  ClassPredicateBuilder areAssignableToTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        patternList.map(classAssignableToTypeNameMatching),
        description: 'are assignable to type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for assignability type name regex rules.
extension ClassAssignableToTypeNameMatchingShouldRules on ClassShouldBuilder {
  /// Requires matching classes to be assignable to a type whose name matches [pattern].
  HeimdallRule<HeimdallDeclaration> beAssignableToTypeNameMatching(
    RegExp pattern,
  ) {
    return satisfy(_classShouldBeAssignableToTypeNameMatching(pattern));
  }

  /// Requires matching classes to not be assignable to a type whose name matches [pattern].
  HeimdallRule<HeimdallDeclaration> notBeAssignableToTypeNameMatching(
    RegExp pattern,
  ) {
    return satisfy(_classShouldBeAssignableToTypeNameMatching(pattern, negated: true));
  }

  /// Requires matching classes to be assignable to a type name matching at least one regex in [patterns].
  HeimdallRule<HeimdallDeclaration> beAssignableToTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        patternList.map(_classShouldBeAssignableToTypeNameMatching),
        description: 'be assignable to type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires matching classes to be assignable to type names matching every regex in [patterns].
  HeimdallRule<HeimdallDeclaration> beAssignableToTypeNameMatchingAllOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        patternList.map(_classShouldBeAssignableToTypeNameMatching),
        description: 'be assignable to type names matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires matching classes to be assignable to no type name matching [patterns].
  HeimdallRule<HeimdallDeclaration> beAssignableToTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        patternList.map(_classShouldBeAssignableToTypeNameMatching),
        description: 'be assignable to type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldBeAssignableToTypeNameMatching(RegExp pattern, {bool negated = false}) => classTypeCondition(
  classAssignableToTypeNameMatching(pattern),
  description: 'be assignable to type name matching ${pattern.displayPattern}',
  failureRequirement: 'be assignable to a type name matching ${pattern.displayPattern}',
  matchDescription: 'is assignable to a type name matching ${pattern.displayPattern}',
  negated: negated,
);
