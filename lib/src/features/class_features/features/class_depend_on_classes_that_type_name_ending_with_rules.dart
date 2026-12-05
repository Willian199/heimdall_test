import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_dependency_rule_helpers.dart';

/// Predicate-side DSL for dependency target type name suffix rules.
extension ClassDependOnClassesThatTypeNameEndingWithPredicateRules on ClassPredicateBuilder {
  /// Selects declarations that depend on a class whose type name ends with [suffix].
  ClassPredicateBuilder dependOnClassesWithTypeNameEndingWith(String suffix) {
    return satisfy(classDependsOnTarget(_targetTypeNameEndsWith(suffix)));
  }

  /// Selects declarations that do not depend on a class whose type name ends with [suffix].
  ClassPredicateBuilder notDependOnClassesWithTypeNameEndingWith(String suffix) {
    return satisfy(classDoesNotDependOnTarget(_targetTypeNameEndsWith(suffix)));
  }

  /// Selects declarations that depend on every target suffix in [suffixes].
  ClassPredicateBuilder dependOnAllClassesWithTypeNameEndingWith(
    Iterable<String> suffixes,
  ) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.allOf(
        suffixList.map(_targetTypeNameEndsWith).map(classDependsOnTarget),
        description: 'depend on all classes with type name ending with ${suffixList.join(', ')}',
      ),
    );
  }

  /// Selects declarations that depend on at least one target suffix in [suffixes].
  ClassPredicateBuilder dependOnAnyClassesWithTypeNameEndingWith(
    Iterable<String> suffixes,
  ) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        suffixList.map(_targetTypeNameEndsWith).map(classDependsOnTarget),
        description: 'depend on any class with type name ending with ${suffixList.join(', ')}',
      ),
    );
  }

  /// Selects declarations that depend on none of [suffixes].
  ClassPredicateBuilder dependOnNoClassesWithTypeNameEndingWith(
    Iterable<String> suffixes,
  ) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        suffixList.map(_targetTypeNameEndsWith).map(classDependsOnTarget),
        description: 'depend on no class with type name ending with ${suffixList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for dependency target type name suffix rules.
extension ClassDependOnClassesThatTypeNameEndingWithShouldRules on ClassShouldBuilder {
  /// Requires matching classes to depend on a class whose type name ends with [suffix].
  HeimdallRule<HeimdallDeclaration> dependOnClassesWithTypeNameEndingWith(
    String suffix,
  ) {
    return satisfy(classShouldDependOnTarget(_targetTypeNameEndsWith(suffix)));
  }

  /// Requires matching classes to not depend on a class whose type name ends with [suffix].
  HeimdallRule<HeimdallDeclaration> notDependOnClassesWithTypeNameEndingWith(
    String suffix,
  ) {
    return satisfy(classShouldNotDependOnTarget(_targetTypeNameEndsWith(suffix)));
  }

  /// Requires matching classes to depend on every target suffix in [suffixes].
  HeimdallRule<HeimdallDeclaration> dependOnAllClassesWithTypeNameEndingWith(
    Iterable<String> suffixes,
  ) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        suffixList.map(_targetTypeNameEndsWith).map(classShouldDependOnTarget),
        description: 'depend on all classes with type name ending with ${suffixList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to depend on at least one target suffix in [suffixes].
  HeimdallRule<HeimdallDeclaration> dependOnAnyClassesWithTypeNameEndingWith(
    Iterable<String> suffixes,
  ) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        suffixList.map(_targetTypeNameEndsWith).map(classShouldDependOnTarget),
        description: 'depend on any class with type name ending with ${suffixList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to depend on none of [suffixes].
  HeimdallRule<HeimdallDeclaration> dependOnNoClassesWithTypeNameEndingWith(
    Iterable<String> suffixes,
  ) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        suffixList.map(_targetTypeNameEndsWith).map(classShouldDependOnTarget),
        description: 'depend on no class with type name ending with ${suffixList.join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _targetTypeNameEndsWith(
  String suffix,
) {
  return HeimdallPredicate(
    'ends with $suffix',
    (item, _) => item.name.endsWith(suffix),
  );
}
