import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for mixin type regex rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension ClassMixinTypeNameMatchingPredicateRules on ClassPredicateBuilder {
  /// Selects classes that mix in a type whose name matches [pattern].
  ClassPredicateBuilder applyMixinTypeNameMatching(RegExp pattern, {TypeResolution resolution = TypeResolution.hierarchy, String? fromPackage}) {
    return satisfy(classMixesInTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects classes that do not mix in a type whose name matches [pattern].
  ClassPredicateBuilder notApplyMixinTypeNameMatching(RegExp pattern, {TypeResolution resolution = TypeResolution.hierarchy, String? fromPackage}) {
    return satisfy(
      negativeTypePredicate(
        relationshipDescription('not apply a mixin with type name matching ${pattern.displayPattern}', resolution, fromPackage),
        classMixesInTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects classes that mix in a type name matching at least one regex in [patterns].
  ClassPredicateBuilder applyMixinTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        patternList.map((value) => classMixesInTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'apply a mixin with type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Selects classes that mix in types matching every regex in [patterns].
  ClassPredicateBuilder applyMixinTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        patternList.map((value) => classMixesInTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'mixin types matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Selects classes that mix in no type name matching [patterns].
  ClassPredicateBuilder applyMixinTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        patternList.map((value) => classMixesInTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'apply a mixin with type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }
}

/// Condition-side DSL for mixin type regex rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension ClassMixinTypeNameMatchingShouldRules on ClassShouldBuilder {
  /// Requires matching classes to mix in a type whose name matches [pattern].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_classShouldMixinTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to not mix in a type whose name matches [pattern].
  HeimdallRule<HeimdallDeclaration> notApplyMixinTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_classShouldMixinTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage, negated: true));
  }

  /// Requires matching classes to mix in a type name matching at least one regex in [patterns].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        patternList.map((value) => _classShouldMixinTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'apply a mixin with type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Requires matching classes to mix in types matching every regex in [patterns].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        patternList.map((value) => _classShouldMixinTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'mixin types matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Requires matching classes to mix in no type name matching [patterns].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        patternList.map((value) => _classShouldMixinTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'apply a mixin with type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldMixinTypeNameMatching(
  RegExp pattern, {
  required TypeResolution resolution,
  required String? fromPackage,
  bool negated = false,
}) => classTypeCondition(
  classMixesInTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage),
  matchDescription: relationshipDescription('applies a mixin with type name matching ${pattern.displayPattern}', resolution, fromPackage),
  negated: negated,
);
