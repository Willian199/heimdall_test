import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for implemented type suffix rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension ClassImplementTypeNameEndingWithPredicateRules on ClassPredicateBuilder {
  /// Selects classes that implement a type whose name ends with [suffix].
  ClassPredicateBuilder implementTypeNameEndingWith(String suffix, {TypeResolution resolution = TypeResolution.hierarchy, String? fromPackage}) {
    return satisfy(classImplementsTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects classes that do not implement a type whose name ends with [suffix].
  ClassPredicateBuilder notImplementTypeNameEndingWith(String suffix, {TypeResolution resolution = TypeResolution.hierarchy, String? fromPackage}) {
    return satisfy(
      negativeTypePredicate(
        relationshipDescription('not implement type name ending with $suffix', resolution, fromPackage),
        classImplementsTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects classes that implement a type name ending with at least one suffix in [suffixes].
  ClassPredicateBuilder implementTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        suffixList.map((value) => classImplementsTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement type name ending with any of ${suffixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects classes that implement type names ending with every suffix in [suffixes].
  ClassPredicateBuilder implementTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.allOf(
        suffixList.map((value) => classImplementsTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement type names ending with all of ${suffixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects classes that implement no type name ending with [suffixes].
  ClassPredicateBuilder implementTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        suffixList.map((value) => classImplementsTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement type name ending with none of ${suffixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

/// Condition-side DSL for implemented type suffix rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension ClassImplementTypeNameEndingWithShouldRules on ClassShouldBuilder {
  /// Requires matching classes to implement a type whose name ends with [suffix].
  HeimdallRule<HeimdallDeclaration> implementTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_classShouldImplementTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to not implement a type whose name ends with [suffix].
  HeimdallRule<HeimdallDeclaration> notImplementTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_classShouldImplementTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage, negated: true));
  }

  /// Requires matching classes to implement a type name ending with at least one suffix in [suffixes].
  HeimdallRule<HeimdallDeclaration> implementTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        suffixList.map((value) => _classShouldImplementTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement type name ending with any of ${suffixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Requires matching classes to implement type names ending with every suffix in [suffixes].
  HeimdallRule<HeimdallDeclaration> implementTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        suffixList.map((value) => _classShouldImplementTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement type names ending with all of ${suffixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Requires matching classes to implement no type name ending with [suffixes].
  HeimdallRule<HeimdallDeclaration> implementTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        suffixList.map((value) => _classShouldImplementTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement type name ending with none of ${suffixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldImplementTypeNameEndingWith(
  String suffix, {
  required TypeResolution resolution,
  required String? fromPackage,
  bool negated = false,
}) => classTypeCondition(
  classImplementsTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage),
  failureRequirement: relationshipDescription('implement a type name ending with $suffix', resolution, fromPackage),
  negated: negated,
);
