import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for assignability suffix rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassAssignableToTypeNameEndingWithPredicateRules on ClassPredicateBuilder {
  /// Selects declarations assignable to a type whose name ends with [suffix].
  ClassPredicateBuilder areAssignableToTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(classAssignableToTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects declarations not assignable to a type whose name ends with [suffix].
  ClassPredicateBuilder areNotAssignableToTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(
      negativeTypePredicate(
        'are not assignable to type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
        classAssignableToTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects declarations assignable to a type name ending with at least one suffix in [suffixes].
  ClassPredicateBuilder areAssignableToTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        suffixList.map((value) => classAssignableToTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are assignable to type name ending with any of ${suffixList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects declarations assignable to type names ending with every suffix in [suffixes].
  ClassPredicateBuilder areAssignableToTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.allOf(
        suffixList.map((value) => classAssignableToTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are assignable to type names ending with all of ${suffixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects declarations assignable to no type name ending with [suffixes].
  ClassPredicateBuilder areAssignableToTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        suffixList.map((value) => classAssignableToTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are assignable to type name ending with none of ${suffixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

/// Condition-side DSL for assignability suffix rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassAssignableToTypeNameEndingWithShouldRules on ClassShouldBuilder {
  /// Requires matching classes to be assignable to a type whose name ends with [suffix].
  HeimdallRule<HeimdallDeclaration> beAssignableToTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_classShouldBeAssignableToTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to not be assignable to a type whose name ends with [suffix].
  HeimdallRule<HeimdallDeclaration> notBeAssignableToTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_classShouldBeAssignableToTypeNameEndingWith(suffix, negated: true, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to be assignable to a type name ending with at least one suffix in [suffixes].
  HeimdallRule<HeimdallDeclaration> beAssignableToTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        suffixList.map((value) => _classShouldBeAssignableToTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be assignable to type name ending with any of ${suffixList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires matching classes to be assignable to type names ending with every suffix in [suffixes].
  HeimdallRule<HeimdallDeclaration> beAssignableToTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        suffixList.map((value) => _classShouldBeAssignableToTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be assignable to type names ending with all of ${suffixList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires matching classes to be assignable to no type name ending with [suffixes].
  HeimdallRule<HeimdallDeclaration> beAssignableToTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        suffixList.map((value) => _classShouldBeAssignableToTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be assignable to type name ending with none of ${suffixList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldBeAssignableToTypeNameEndingWith(
  String suffix, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
  bool negated = false,
}) => classTypeCondition(
  classAssignableToTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage),
  description: 'be assignable to type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
  failureRequirement: 'be assignable to a type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
  negated: negated,
);
