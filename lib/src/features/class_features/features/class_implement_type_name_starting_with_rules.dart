import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for implemented type prefix rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension ClassImplementStartingWithPredicateRules on ClassPredicateBuilder {
  /// Selects classes that implement a type whose name starts with [prefix].
  ClassPredicateBuilder implementTypeNameStartingWith(String prefix, {TypeResolution resolution = TypeResolution.hierarchy, String? fromPackage}) {
    return satisfy(classImplementsTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects classes that do not implement a type whose name starts with [prefix].
  ClassPredicateBuilder notImplementTypeNameStartingWith(String prefix, {TypeResolution resolution = TypeResolution.hierarchy, String? fromPackage}) {
    return satisfy(
      negativeTypePredicate(
        relationshipDescription('not implement type name starting with $prefix', resolution, fromPackage),
        classImplementsTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects classes that implement a type name starting with at least one prefix in [prefixes].
  ClassPredicateBuilder implementTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        prefixList.map((value) => classImplementsTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement type name starting with any of ${prefixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects classes that implement type names starting with every prefix in [prefixes].
  ClassPredicateBuilder implementTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.allOf(
        prefixList.map((value) => classImplementsTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement type name starting with all of ${prefixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects classes that implement no type name starting with [prefixes].
  ClassPredicateBuilder implementTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        prefixList.map((value) => classImplementsTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement type name starting with none of ${prefixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

/// Condition-side DSL for implemented type prefix rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension ClassImplementStartingWithShouldRules on ClassShouldBuilder {
  /// Requires matching classes to implement a type whose name starts with [prefix].
  HeimdallRule<HeimdallDeclaration> implementTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_classShouldImplementStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to not implement a type whose name starts with [prefix].
  HeimdallRule<HeimdallDeclaration> notImplementTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_classShouldImplementStartingWith(prefix, resolution: resolution, fromPackage: fromPackage, negated: true));
  }

  /// Requires matching classes to implement a type name starting with at least one prefix in [prefixes].
  HeimdallRule<HeimdallDeclaration> implementTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.anyOf(
        prefixList.map((value) => _classShouldImplementStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement type name starting with any of ${prefixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Requires matching classes to implement type names starting with every prefix in [prefixes].
  HeimdallRule<HeimdallDeclaration> implementTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.allOf(
        prefixList.map((value) => _classShouldImplementStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement type name starting with all of ${prefixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Requires matching classes to implement no type name starting with [prefixes].
  HeimdallRule<HeimdallDeclaration> implementTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.noneOf(
        prefixList.map((value) => _classShouldImplementStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement type name starting with none of ${prefixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldImplementStartingWith(
  String prefix, {
  required TypeResolution resolution,
  required String? fromPackage,
  bool negated = false,
}) => classTypeCondition(
  classImplementsTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage),
  failureRequirement: relationshipDescription('implement a type name starting with $prefix', resolution, fromPackage),
  negated: negated,
);
