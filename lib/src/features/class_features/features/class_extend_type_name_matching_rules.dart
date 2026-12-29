import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for superclass type name regex rules.
extension ClassExtendTypeNameMatchingPredicateRules on ClassPredicateBuilder {
  /// Selects classes that extend a type whose name matches [pattern].
  ClassPredicateBuilder extendTypeNameMatching(RegExp pattern) {
    return satisfy(classExtendsTypeNameMatching(pattern));
  }

  /// Selects classes that do not extend a type whose name matches [pattern].
  ClassPredicateBuilder notExtendTypeNameMatching(RegExp pattern) {
    return satisfy(negativeTypePredicate('not extend type name matching ${pattern.displayPattern}', classExtendsTypeNameMatching(pattern)));
  }

  /// Selects classes that extend a type name matching at least one regex in [patterns].
  ClassPredicateBuilder extendTypeNameMatchingAnyOf(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        patternList.map(classExtendsTypeNameMatching),
        description: 'extend type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects classes that extend types matching every regex in [patterns].
  ClassPredicateBuilder extendTypeNameMatchingAllOf(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        patternList.map(classExtendsTypeNameMatching),
        description: 'extend types matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects classes that extend no type name matching [patterns].
  ClassPredicateBuilder extendTypeNameMatchingNoneOf(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        patternList.map(classExtendsTypeNameMatching),
        description: 'extend type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for superclass type name regex rules.
extension ClassExtendTypeNameMatchingShouldRules on ClassShouldBuilder {
  /// Requires matching classes to extend a type whose name matches [pattern].
  HeimdallRule<HeimdallDeclaration> extendTypeNameMatching(RegExp pattern) {
    return satisfy(_classShouldExtendTypeNameMatching(pattern));
  }

  /// Requires matching classes to not extend a type whose name matches [pattern].
  HeimdallRule<HeimdallDeclaration> notExtendTypeNameMatching(RegExp pattern) {
    return satisfy(_classShouldExtendTypeNameMatching(pattern, negated: true));
  }

  /// Requires matching classes to extend a type name matching at least one regex in [patterns].
  HeimdallRule<HeimdallDeclaration> extendTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        patternList.map(_classShouldExtendTypeNameMatching),
        description: 'extend type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires matching classes to extend types matching every regex in [patterns].
  HeimdallRule<HeimdallDeclaration> extendTypeNameMatchingAllOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        patternList.map(_classShouldExtendTypeNameMatching),
        description: 'extend types matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires matching classes to extend no type name matching [patterns].
  HeimdallRule<HeimdallDeclaration> extendTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        patternList.map(_classShouldExtendTypeNameMatching),
        description: 'extend type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldExtendTypeNameMatching(RegExp pattern, {bool negated = false}) => classTypeCondition(
  classExtendsTypeNameMatching(pattern),
  failureRequirement: 'extend a type name matching ${pattern.displayPattern}',
  matchDescription: 'extends a type name matching ${pattern.displayPattern}',
  negated: negated,
);
