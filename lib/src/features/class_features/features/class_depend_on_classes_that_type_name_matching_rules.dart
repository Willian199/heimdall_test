import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/type_dependency_query.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for dependency target type name regex rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassDependOnClassesThatTypeNameMatchingPredicateRules on ClassPredicateBuilder {
  /// Selects declarations that depend on a class whose type name matches [pattern].
  ClassPredicateBuilder dependOnClassesWithTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_targetTypeNameMatches(pattern, resolution: resolution, fromPackage: fromPackage).predicate());
  }

  /// Selects declarations that do not depend on a class whose type name matches [pattern].
  ClassPredicateBuilder notDependOnClassesWithTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_targetTypeNameMatches(pattern, resolution: resolution, fromPackage: fromPackage).predicate(prohibited: true));
  }

  /// Selects declarations that depend on every target pattern in [patterns].
  ClassPredicateBuilder dependOnAllClassesWithTypeNameMatching(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        patternList.map((value) => _targetTypeNameMatches(value, resolution: resolution, fromPackage: fromPackage).predicate()),
        description: 'depend on all classes with type name matching ${patternList.map((pattern) => pattern.displayPattern).join(', ')}'
            .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects declarations that depend on at least one target pattern in [patterns].
  ClassPredicateBuilder dependOnAnyClassesWithTypeNameMatching(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        patternList.map((value) => _targetTypeNameMatches(value, resolution: resolution, fromPackage: fromPackage).predicate()),
        description: 'depend on any class with type name matching ${patternList.map((pattern) => pattern.displayPattern).join(', ')}'
            .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects declarations that depend on none of [patterns].
  ClassPredicateBuilder dependOnNoClassesWithTypeNameMatching(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        patternList.map((value) => _targetTypeNameMatches(value, resolution: resolution, fromPackage: fromPackage).predicate()),
        description: 'depend on no class with type name matching ${patternList.map((pattern) => pattern.displayPattern).join(', ')}'
            .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for dependency target type name regex rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassDependOnClassesThatTypeNameMatchingShouldRules on ClassShouldBuilder {
  /// Requires matching classes to depend on a class whose type name matches [pattern].
  HeimdallRule<HeimdallDeclaration> dependOnClassesWithTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_targetTypeNameMatches(pattern, resolution: resolution, fromPackage: fromPackage).condition());
  }

  /// Requires matching classes to not depend on a class whose type name matches [pattern].
  HeimdallRule<HeimdallDeclaration> notDependOnClassesWithTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_targetTypeNameMatches(pattern, resolution: resolution, fromPackage: fromPackage).condition(prohibited: true));
  }

  /// Requires matching classes to depend on every target pattern in [patterns].
  HeimdallRule<HeimdallDeclaration> dependOnAllClassesWithTypeNameMatching(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        patternList.map((value) => _targetTypeNameMatches(value, resolution: resolution, fromPackage: fromPackage).condition()),
        description: 'depend on all classes with type name matching ${patternList.map((pattern) => pattern.displayPattern).join(', ')}'
            .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires matching classes to depend on at least one target pattern in [patterns].
  HeimdallRule<HeimdallDeclaration> dependOnAnyClassesWithTypeNameMatching(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        patternList.map((value) => _targetTypeNameMatches(value, resolution: resolution, fromPackage: fromPackage).condition()),
        description: 'depend on any class with type name matching ${patternList.map((pattern) => pattern.displayPattern).join(', ')}'
            .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires matching classes to depend on none of [patterns].
  HeimdallRule<HeimdallDeclaration> dependOnNoClassesWithTypeNameMatching(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        patternList.map((value) => _targetTypeNameMatches(value, resolution: resolution, fromPackage: fromPackage).condition()),
        description: 'depend on no class with type name matching ${patternList.map((pattern) => pattern.displayPattern).join(', ')}'
            .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

TypeDependencyQuery _targetTypeNameMatches(RegExp pattern, {TypeResolution resolution = TypeResolution.textual, String? fromPackage}) {
  return TypeDependencyQuery(
    'matches ${pattern.displayPattern}',
    (value) => pattern.hasMatch(value),
    resolution,
    fromPackage,
    reportMatch: true,
  );
}
