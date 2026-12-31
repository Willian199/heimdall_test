import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/type_dependency_query.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for dependency target type name suffix rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassDependOnClassesThatTypeNameEndingWithPredicateRules on ClassPredicateBuilder {
  /// Selects declarations that depend on a class whose type name ends with [suffix].
  ClassPredicateBuilder dependOnClassesWithTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_targetTypeNameEndsWith(suffix, resolution: resolution, fromPackage: fromPackage).predicate());
  }

  /// Selects declarations that do not depend on a class whose type name ends with [suffix].
  ClassPredicateBuilder notDependOnClassesWithTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_targetTypeNameEndsWith(suffix, resolution: resolution, fromPackage: fromPackage).predicate(prohibited: true));
  }

  /// Selects declarations that depend on every target suffix in [suffixes].
  ClassPredicateBuilder dependOnAllClassesWithTypeNameEndingWith(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.allOf(
        suffixList.map((value) => _targetTypeNameEndsWith(value, resolution: resolution, fromPackage: fromPackage).predicate()),
        description: 'depend on all classes with type name ending with ${suffixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects declarations that depend on at least one target suffix in [suffixes].
  ClassPredicateBuilder dependOnAnyClassesWithTypeNameEndingWith(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        suffixList.map((value) => _targetTypeNameEndsWith(value, resolution: resolution, fromPackage: fromPackage).predicate()),
        description: 'depend on any class with type name ending with ${suffixList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects declarations that depend on none of [suffixes].
  ClassPredicateBuilder dependOnNoClassesWithTypeNameEndingWith(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        suffixList.map((value) => _targetTypeNameEndsWith(value, resolution: resolution, fromPackage: fromPackage).predicate()),
        description: 'depend on no class with type name ending with ${suffixList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for dependency target type name suffix rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassDependOnClassesThatTypeNameEndingWithShouldRules on ClassShouldBuilder {
  /// Requires matching classes to depend on a class whose type name ends with [suffix].
  HeimdallRule<HeimdallDeclaration> dependOnClassesWithTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_targetTypeNameEndsWith(suffix, resolution: resolution, fromPackage: fromPackage).condition());
  }

  /// Requires matching classes to not depend on a class whose type name ends with [suffix].
  HeimdallRule<HeimdallDeclaration> notDependOnClassesWithTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_targetTypeNameEndsWith(suffix, resolution: resolution, fromPackage: fromPackage).condition(prohibited: true));
  }

  /// Requires matching classes to depend on every target suffix in [suffixes].
  HeimdallRule<HeimdallDeclaration> dependOnAllClassesWithTypeNameEndingWith(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        suffixList.map((value) => _targetTypeNameEndsWith(value, resolution: resolution, fromPackage: fromPackage).condition()),
        description: 'depend on all classes with type name ending with ${suffixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires matching classes to depend on at least one target suffix in [suffixes].
  HeimdallRule<HeimdallDeclaration> dependOnAnyClassesWithTypeNameEndingWith(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        suffixList.map((value) => _targetTypeNameEndsWith(value, resolution: resolution, fromPackage: fromPackage).condition()),
        description: 'depend on any class with type name ending with ${suffixList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires matching classes to depend on none of [suffixes].
  HeimdallRule<HeimdallDeclaration> dependOnNoClassesWithTypeNameEndingWith(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        suffixList.map((value) => _targetTypeNameEndsWith(value, resolution: resolution, fromPackage: fromPackage).condition()),
        description: 'depend on no class with type name ending with ${suffixList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

TypeDependencyQuery _targetTypeNameEndsWith(String suffix, {TypeResolution resolution = TypeResolution.textual, String? fromPackage}) {
  return TypeDependencyQuery(
    'ends with $suffix',
    (value) => value.endsWith(suffix),
    resolution,
    fromPackage,
  );
}
