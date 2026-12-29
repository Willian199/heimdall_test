import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for implemented type regex rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension ClassImplementTypeNameMatchingPredicateRules on ClassPredicateBuilder {
  /// Selects classes that implement a type whose name matches [pattern].
  ClassPredicateBuilder implementTypeNameMatching(RegExp pattern, {TypeResolution resolution = TypeResolution.hierarchy, String? fromPackage}) {
    return satisfy(classImplementsTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects classes that do not implement a type whose name matches [pattern].
  ClassPredicateBuilder notImplementTypeNameMatching(RegExp pattern, {TypeResolution resolution = TypeResolution.hierarchy, String? fromPackage}) {
    return satisfy(
      negativeTypePredicate(
        relationshipDescription('not implement type name matching ${pattern.displayPattern}', resolution, fromPackage),
        classImplementsTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects classes that implement a type name matching at least one regex in [patterns].
  ClassPredicateBuilder implementTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        patternList.map((value) => classImplementsTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'implement type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Selects classes that implement types matching every regex in [patterns].
  ClassPredicateBuilder implementTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        patternList.map((value) => classImplementsTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'implement types matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Selects classes that implement no type name matching [patterns].
  ClassPredicateBuilder implementTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        patternList.map((value) => classImplementsTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'implement type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }
}

/// Condition-side DSL for implemented type regex rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension ClassImplementTypeNameMatchingShouldRules on ClassShouldBuilder {
  /// Requires matching classes to implement a type whose type matches [pattern].
  HeimdallRule<HeimdallDeclaration> implementTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_classShouldImplementTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to not implement a type whose name matches [pattern].
  HeimdallRule<HeimdallDeclaration> notImplementTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_classShouldImplementTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage, negated: true));
  }

  /// Requires matching classes to implement a type name matching at least one regex in [patterns].
  HeimdallRule<HeimdallDeclaration> implementTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        patternList.map((value) => _classShouldImplementTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'implement type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Requires matching classes to implement types matching every regex in [patterns].
  HeimdallRule<HeimdallDeclaration> implementTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        patternList.map((value) => _classShouldImplementTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'implement type name matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Requires matching classes to implement no type name matching [patterns].
  HeimdallRule<HeimdallDeclaration> implementTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        patternList.map((value) => _classShouldImplementTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'implement type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldImplementTypeNameMatching(
  RegExp pattern, {
  required TypeResolution resolution,
  required String? fromPackage,
  bool negated = false,
}) => classTypeCondition(
  classImplementsTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage),
  failureRequirement: relationshipDescription('implement a type name matching ${pattern.displayPattern}', resolution, fromPackage),
  matchDescription: relationshipDescription('implements a type name matching ${pattern.displayPattern}', resolution, fromPackage),
  negated: negated,
);
