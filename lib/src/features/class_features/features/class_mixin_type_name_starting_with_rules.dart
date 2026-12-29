import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for class mixin prefix rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension ClassMixinTypeNameStartingWithPredicateRules on ClassPredicateBuilder {
  /// Selects classes that mix in a type whose name starts with [prefix].
  ClassPredicateBuilder applyMixinTypeNameStartingWith(String prefix, {TypeResolution resolution = TypeResolution.hierarchy, String? fromPackage}) {
    return satisfy(classMixesInTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects classes that do not mix in a type whose name starts with [prefix].
  ClassPredicateBuilder notApplyMixinTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(
      negativeTypePredicate(
        relationshipDescription('not apply a mixin with type name starting with $prefix', resolution, fromPackage),
        classMixesInTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects classes that mix in a type name starting with at least one prefix in [prefixes].
  ClassPredicateBuilder applyMixinTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        prefixList.map((value) => classMixesInTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('apply a mixin with type name starting with any of ${prefixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects classes that mix in type names starting with every prefix in [prefixes].
  ClassPredicateBuilder applyMixinTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.allOf(
        prefixList.map((value) => classMixesInTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('apply mixins with type names starting with all of ${prefixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects classes that mix in no type name starting with [prefixes].
  ClassPredicateBuilder applyMixinTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        prefixList.map((value) => classMixesInTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('apply a mixin with type name starting with none of ${prefixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

/// Condition-side DSL for class mixin prefix rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension ClassMixinTypeNameStartingWithShouldRules on ClassShouldBuilder {
  /// Requires matching classes to mix in a type whose name starts with [prefix].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_classShouldMixinTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to not mix in a type whose name starts with [prefix].
  HeimdallRule<HeimdallDeclaration> notApplyMixinTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_classShouldMixinTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage, negated: true));
  }

  /// Requires matching classes to mix in a type name starting with at least one prefix in [prefixes].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.anyOf(
        prefixList.map((value) => _classShouldMixinTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('apply a mixin with type name starting with any of ${prefixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Requires matching classes to mix in type names starting with every prefix in [prefixes].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.allOf(
        prefixList.map((value) => _classShouldMixinTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('apply mixins with type names starting with all of ${prefixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Requires matching classes to mix in no type name starting with [prefixes].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.noneOf(
        prefixList.map((value) => _classShouldMixinTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('apply a mixin with type name starting with none of ${prefixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldMixinTypeNameStartingWith(
  String prefix, {
  required TypeResolution resolution,
  required String? fromPackage,
  bool negated = false,
}) => classTypeCondition(
  classMixesInTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage),
  description: relationshipDescription('apply a mixin with type name starting with $prefix', resolution, fromPackage),
  negated: negated,
);
