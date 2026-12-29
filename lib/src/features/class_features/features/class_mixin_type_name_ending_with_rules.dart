import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for class mixin suffix rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension ClassMixinTypeNameEndingWithPredicateRules on ClassPredicateBuilder {
  /// Selects classes that mix in a type whose name ends with [suffix].
  ClassPredicateBuilder applyMixinTypeNameEndingWith(String suffix, {TypeResolution resolution = TypeResolution.hierarchy, String? fromPackage}) {
    return satisfy(classMixesInTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects classes that do not mix in a type whose name ends with [suffix].
  ClassPredicateBuilder notApplyMixinTypeNameEndingWith(String suffix, {TypeResolution resolution = TypeResolution.hierarchy, String? fromPackage}) {
    return satisfy(
      negativeTypePredicate(
        relationshipDescription('not apply a mixin with type name ending with $suffix', resolution, fromPackage),
        classMixesInTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects classes that mix in a type name ending with at least one suffix in [suffixes].
  ClassPredicateBuilder applyMixinTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        suffixList.map((value) => classMixesInTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('apply a mixin with type name ending with any of ${suffixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects classes that mix in type names ending with every suffix in [suffixes].
  ClassPredicateBuilder applyMixinTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.allOf(
        suffixList.map((value) => classMixesInTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('apply mixins with type names ending with all of ${suffixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects classes that mix in no type name ending with [suffixes].
  ClassPredicateBuilder applyMixinTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        suffixList.map((value) => classMixesInTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('apply a mixin with type name ending with none of ${suffixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

/// Condition-side DSL for class mixin suffix rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension ClassMixinTypeNameEndingWithShouldRules on ClassShouldBuilder {
  /// Requires matching classes to mix in a type whose name ends with [suffix].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_classShouldMixinTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to not mix in a type whose name ends with [suffix].
  HeimdallRule<HeimdallDeclaration> notApplyMixinTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_classShouldMixinTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage, negated: true));
  }

  /// Requires matching classes to mix in a type name ending with at least one suffix in [suffixes].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        suffixList.map((value) => _classShouldMixinTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('apply a mixin with type name ending with any of ${suffixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Requires matching classes to mix in type names ending with every suffix in [suffixes].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        suffixList.map((value) => _classShouldMixinTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('apply mixins with type names ending with all of ${suffixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Requires matching classes to mix in no type name ending with [suffixes].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        suffixList.map((value) => _classShouldMixinTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('apply a mixin with type name ending with none of ${suffixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldMixinTypeNameEndingWith(
  String suffix, {
  required TypeResolution resolution,
  required String? fromPackage,
  bool negated = false,
}) => classTypeCondition(
  classMixesInTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage),
  description: relationshipDescription('apply a mixin with type name ending with $suffix', resolution, fromPackage),
  negated: negated,
);
