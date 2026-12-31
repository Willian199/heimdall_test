import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for assignability prefix rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassAssignableToTypeNameStartingWithPredicateRules on ClassPredicateBuilder {
  /// Selects declarations assignable to a type whose name starts with [prefix].
  ClassPredicateBuilder areAssignableToTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(classAssignableToTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects declarations not assignable to a type whose name starts with [prefix].
  ClassPredicateBuilder areNotAssignableToTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(
      negativeTypePredicate(
        'are not assignable to type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
        classAssignableToTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects declarations assignable to a type name starting with at least one prefix in [prefixes].
  ClassPredicateBuilder areAssignableToTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        prefixList.map((value) => classAssignableToTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are assignable to type name starting with any of ${prefixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects declarations assignable to type names starting with every prefix in [prefixes].
  ClassPredicateBuilder areAssignableToTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.allOf(
        prefixList.map((value) => classAssignableToTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are assignable to type names starting with all of ${prefixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects declarations assignable to no type name starting with [prefixes].
  ClassPredicateBuilder areAssignableToTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        prefixList.map((value) => classAssignableToTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are assignable to type name starting with none of ${prefixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

/// Condition-side DSL for assignability prefix rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassAssignableToTypeNameStartingWithShouldRules on ClassShouldBuilder {
  /// Requires matching classes to be assignable to a type whose name starts with [prefix].
  HeimdallRule<HeimdallDeclaration> beAssignableToTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_classShouldBeAssignableToTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to not be assignable to a type whose name starts with [prefix].
  HeimdallRule<HeimdallDeclaration> notBeAssignableToTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_classShouldBeAssignableToTypeNameStartingWith(prefix, negated: true, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to be assignable to a type name starting with at least one prefix in [prefixes].
  HeimdallRule<HeimdallDeclaration> beAssignableToTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.anyOf(
        prefixList.map((value) => _classShouldBeAssignableToTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be assignable to type name starting with any of ${prefixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires matching classes to be assignable to type names starting with every prefix in [prefixes].
  HeimdallRule<HeimdallDeclaration> beAssignableToTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.allOf(
        prefixList.map((value) => _classShouldBeAssignableToTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be assignable to type names starting with all of ${prefixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires matching classes to be assignable to no type name starting with [prefixes].
  HeimdallRule<HeimdallDeclaration> beAssignableToTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.noneOf(
        prefixList.map((value) => _classShouldBeAssignableToTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be assignable to type name starting with none of ${prefixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldBeAssignableToTypeNameStartingWith(
  String prefix, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
  bool negated = false,
}) => classTypeCondition(
  classAssignableToTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage),
  description: 'be assignable to type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
  failureRequirement: 'be assignable to a type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
  negated: negated,
);
