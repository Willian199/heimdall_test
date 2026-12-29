import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for superclass type name regex rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension ClassExtendTypeNameMatchingPredicateRules on ClassPredicateBuilder {
  /// Selects classes that extend a type whose name matches [pattern].
  ClassPredicateBuilder extendTypeNameMatching(RegExp pattern, {TypeResolution resolution = TypeResolution.hierarchy, String? fromPackage}) {
    return satisfy(classExtendsTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects classes that do not extend a type whose name matches [pattern].
  ClassPredicateBuilder notExtendTypeNameMatching(RegExp pattern, {TypeResolution resolution = TypeResolution.hierarchy, String? fromPackage}) {
    return satisfy(
      negativeTypePredicate(
        relationshipDescription('not extend type name matching ${pattern.displayPattern}', resolution, fromPackage),
        classExtendsTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects classes that extend a type name matching at least one regex in [patterns].
  ClassPredicateBuilder extendTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        patternList.map((value) => classExtendsTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'extend type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Selects classes that extend types matching every regex in [patterns].
  ClassPredicateBuilder extendTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        patternList.map((value) => classExtendsTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'extend types matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Selects classes that extend no type name matching [patterns].
  ClassPredicateBuilder extendTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        patternList.map((value) => classExtendsTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'extend type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }
}

/// Condition-side DSL for superclass type name regex rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension ClassExtendTypeNameMatchingShouldRules on ClassShouldBuilder {
  /// Requires matching classes to extend a type whose name matches [pattern].
  HeimdallRule<HeimdallDeclaration> extendTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_classShouldExtendTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to not extend a type whose name matches [pattern].
  HeimdallRule<HeimdallDeclaration> notExtendTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_classShouldExtendTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage, negated: true));
  }

  /// Requires matching classes to extend a type name matching at least one regex in [patterns].
  HeimdallRule<HeimdallDeclaration> extendTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        patternList.map((value) => _classShouldExtendTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'extend type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Requires matching classes to extend types matching every regex in [patterns].
  HeimdallRule<HeimdallDeclaration> extendTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        patternList.map((value) => _classShouldExtendTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'extend types matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Requires matching classes to extend no type name matching [patterns].
  HeimdallRule<HeimdallDeclaration> extendTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        patternList.map((value) => _classShouldExtendTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'extend type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldExtendTypeNameMatching(
  RegExp pattern, {
  required TypeResolution resolution,
  required String? fromPackage,
  bool negated = false,
}) => classTypeCondition(
  classExtendsTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage),
  failureRequirement: relationshipDescription('extend a type name matching ${pattern.displayPattern}', resolution, fromPackage),
  matchDescription: relationshipDescription('extends a type name matching ${pattern.displayPattern}', resolution, fromPackage),
  negated: negated,
);
