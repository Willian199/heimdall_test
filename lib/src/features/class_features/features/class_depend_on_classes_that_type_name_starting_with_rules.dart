import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/type_dependency_query.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for dependency target type name prefix rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassDependOnClassesThatTypeNameStartingWithPredicateRules on ClassPredicateBuilder {
  /// Selects declarations that depend on a class whose type name starts with [prefix].
  ClassPredicateBuilder dependOnClassesWithTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_targetTypeNameStartsWith(prefix, resolution: resolution, fromPackage: fromPackage).predicate());
  }

  /// Selects declarations that do not depend on a class whose type name starts with [prefix].
  ClassPredicateBuilder notDependOnClassesWithTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_targetTypeNameStartsWith(prefix, resolution: resolution, fromPackage: fromPackage).predicate(prohibited: true));
  }

  /// Selects declarations that depend on every target prefix in [prefixes].
  ClassPredicateBuilder dependOnAllClassesWithTypeNameStartingWith(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.allOf(
        prefixList.map((value) => _targetTypeNameStartsWith(value, resolution: resolution, fromPackage: fromPackage).predicate()),
        description: 'depend on all classes with type name starting with ${prefixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects declarations that depend on at least one target prefix in [prefixes].
  ClassPredicateBuilder dependOnAnyClassesWithTypeNameStartingWith(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        prefixList.map((value) => _targetTypeNameStartsWith(value, resolution: resolution, fromPackage: fromPackage).predicate()),
        description: 'depend on any class with type name starting with ${prefixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects declarations that depend on none of [prefixes].
  ClassPredicateBuilder dependOnNoClassesWithTypeNameStartingWith(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        prefixList.map((value) => _targetTypeNameStartsWith(value, resolution: resolution, fromPackage: fromPackage).predicate()),
        description: 'depend on no class with type name starting with ${prefixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

/// Condition-side DSL for dependency target type name prefix rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassDependOnClassesThatTypeNameStartingWithShouldRules on ClassShouldBuilder {
  /// Requires matching classes to depend on a class whose type name starts with [prefix].
  HeimdallRule<HeimdallDeclaration> dependOnClassesWithTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_targetTypeNameStartsWith(prefix, resolution: resolution, fromPackage: fromPackage).condition());
  }

  /// Requires matching classes to not depend on a class whose type name starts with [prefix].
  HeimdallRule<HeimdallDeclaration> notDependOnClassesWithTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_targetTypeNameStartsWith(prefix, resolution: resolution, fromPackage: fromPackage).condition(prohibited: true));
  }

  /// Requires matching classes to depend on every target prefix in [prefixes].
  HeimdallRule<HeimdallDeclaration> dependOnAllClassesWithTypeNameStartingWith(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.allOf(
        prefixList.map((value) => _targetTypeNameStartsWith(value, resolution: resolution, fromPackage: fromPackage).condition()),
        description: 'depend on all classes with type name starting with ${prefixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires matching classes to depend on at least one target prefix in [prefixes].
  HeimdallRule<HeimdallDeclaration> dependOnAnyClassesWithTypeNameStartingWith(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.anyOf(
        prefixList.map((value) => _targetTypeNameStartsWith(value, resolution: resolution, fromPackage: fromPackage).condition()),
        description: 'depend on any class with type name starting with ${prefixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires matching classes to depend on none of [prefixes].
  HeimdallRule<HeimdallDeclaration> dependOnNoClassesWithTypeNameStartingWith(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.noneOf(
        prefixList.map((value) => _targetTypeNameStartsWith(value, resolution: resolution, fromPackage: fromPackage).condition()),
        description: 'depend on no class with type name starting with ${prefixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

TypeDependencyQuery _targetTypeNameStartsWith(String prefix, {TypeResolution resolution = TypeResolution.textual, String? fromPackage}) {
  return TypeDependencyQuery(
    'starts with $prefix',
    (value) => value.startsWith(prefix),
    resolution,
    fromPackage,
  );
}
