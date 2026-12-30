import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for assignability type name regex rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassAssignableToTypeNameMatchingPredicateRules on ClassPredicateBuilder {
  /// Selects declarations assignable to a type whose name matches [pattern].
  ClassPredicateBuilder areAssignableToTypeNameMatching(RegExp pattern, {TypeResolution resolution = TypeResolution.hierarchy, String? fromPackage}) {
    return satisfy(classAssignableToTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects declarations not assignable to a type whose name matches [pattern].
  ClassPredicateBuilder areNotAssignableToTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(
      negativeTypePredicate(
        'are not assignable to type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
        classAssignableToTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects declarations assignable to a type name matching at least one regex in [patterns].
  ClassPredicateBuilder areAssignableToTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        patternList.map((value) => classAssignableToTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are assignable to type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}'
            .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects declarations assignable to type names matching every regex in [patterns].
  ClassPredicateBuilder areAssignableToTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        patternList.map((value) => classAssignableToTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are assignable to type names matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}'
            .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects declarations assignable to no type name matching [patterns].
  ClassPredicateBuilder areAssignableToTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        patternList.map((value) => classAssignableToTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are assignable to type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}'
            .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for assignability type name regex rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassAssignableToTypeNameMatchingShouldRules on ClassShouldBuilder {
  /// Requires matching classes to be assignable to a type whose name matches [pattern].
  HeimdallRule<HeimdallDeclaration> beAssignableToTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_classShouldBeAssignableToTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to not be assignable to a type whose name matches [pattern].
  HeimdallRule<HeimdallDeclaration> notBeAssignableToTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_classShouldBeAssignableToTypeNameMatching(pattern, negated: true, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to be assignable to a type name matching at least one regex in [patterns].
  HeimdallRule<HeimdallDeclaration> beAssignableToTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        patternList.map((value) => _classShouldBeAssignableToTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be assignable to type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}'
            .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires matching classes to be assignable to type names matching every regex in [patterns].
  HeimdallRule<HeimdallDeclaration> beAssignableToTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        patternList.map((value) => _classShouldBeAssignableToTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be assignable to type names matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}'
            .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires matching classes to be assignable to no type name matching [patterns].
  HeimdallRule<HeimdallDeclaration> beAssignableToTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        patternList.map((value) => _classShouldBeAssignableToTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be assignable to type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}'
            .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldBeAssignableToTypeNameMatching(
  RegExp pattern, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
  bool negated = false,
}) => classTypeCondition(
  classAssignableToTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage),
  description: 'be assignable to type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
  failureRequirement: 'be assignable to a type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
  matchDescription: 'is assignable to a type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
  negated: negated,
);
