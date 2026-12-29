import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for class superclass prefix rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension ClassExtendTypeNameStartingWithPredicateRules on ClassPredicateBuilder {
  /// Selects classes that extend a type whose name starts with [prefix].
  ClassPredicateBuilder extendTypeNameStartingWith(String prefix, {TypeResolution resolution = TypeResolution.hierarchy, String? fromPackage}) {
    return satisfy(classExtendsTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects classes that do not extend a type whose name starts with [prefix].
  ClassPredicateBuilder notExtendTypeNameStartingWith(String prefix, {TypeResolution resolution = TypeResolution.hierarchy, String? fromPackage}) {
    return satisfy(
      negativeTypePredicate(
        relationshipDescription('not extend type name starting with $prefix', resolution, fromPackage),
        classExtendsTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects classes that extend a type name starting with at least one prefix in [prefixes].
  ClassPredicateBuilder extendTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        prefixList.map((value) => classExtendsTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('extend type name starting with any of ${prefixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects classes that extend type names starting with every prefix in [prefixes].
  ClassPredicateBuilder extendTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.allOf(
        prefixList.map((value) => classExtendsTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('extend type names starting with all of ${prefixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects classes that extend no type name starting with [prefixes].
  ClassPredicateBuilder extendTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        prefixList.map((value) => classExtendsTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('extend type name starting with none of ${prefixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

/// Condition-side DSL for class superclass prefix rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension ClassExtendTypeNameStartingWithShouldRules on ClassShouldBuilder {
  /// Requires matching classes to extend a type whose name starts with [prefix].
  HeimdallRule<HeimdallDeclaration> extendTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_classShouldExtendTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to not extend a type whose name starts with [prefix].
  HeimdallRule<HeimdallDeclaration> notExtendTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_classShouldExtendTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage, negated: true));
  }

  /// Requires matching classes to extend a type name starting with at least one prefix in [prefixes].
  HeimdallRule<HeimdallDeclaration> extendTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.anyOf(
        prefixList.map((value) => _classShouldExtendTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('extend type name starting with any of ${prefixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Requires matching classes to extend type names starting with every prefix in [prefixes].
  HeimdallRule<HeimdallDeclaration> extendTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.allOf(
        prefixList.map((value) => _classShouldExtendTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('extend type names starting with all of ${prefixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Requires matching classes to extend no type name starting with [prefixes].
  HeimdallRule<HeimdallDeclaration> extendTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.noneOf(
        prefixList.map((value) => _classShouldExtendTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('extend type name starting with none of ${prefixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldExtendTypeNameStartingWith(
  String prefix, {
  required TypeResolution resolution,
  required String? fromPackage,
  bool negated = false,
}) => classTypeCondition(
  classExtendsTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage),
  failureRequirement: relationshipDescription('extend a type name starting with $prefix', resolution, fromPackage),
  negated: negated,
);
