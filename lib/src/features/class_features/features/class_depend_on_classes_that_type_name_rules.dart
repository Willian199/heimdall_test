import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/type_dependency_query.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for dependency target type name rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassDependOnClassesThatTypeNamePredicateRules on ClassPredicateBuilder {
  /// Selects declarations that depend on a class named [typeName].
  ClassPredicateBuilder dependOnClassesWithTypeName(String typeName, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(_typeNameEquals(typeName, resolution: resolution, fromPackage: fromPackage).predicate());
  }

  /// Selects declarations that do not depend on a class named [typeName].
  ClassPredicateBuilder notDependOnClassesWithTypeName(String typeName, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(_typeNameEquals(typeName, resolution: resolution, fromPackage: fromPackage).predicate(prohibited: true));
  }

  /// Selects declarations that depend on every target type name in [typeNames].
  ClassPredicateBuilder dependOnAllClassesWithTypeName(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.allOf(
        typeList.map((value) => _typeNameEquals(value, resolution: resolution, fromPackage: fromPackage).predicate()),
        description: 'depend on all classes with type name ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects declarations that depend on at least one target type name in [typeNames].
  ClassPredicateBuilder dependOnAnyClassesWithTypeName(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        typeList.map((value) => _typeNameEquals(value, resolution: resolution, fromPackage: fromPackage).predicate()),
        description: 'depend on any class with type name ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects declarations that depend on none of [typeNames].
  ClassPredicateBuilder dependOnNoClassesWithTypeName(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        typeList.map((value) => _typeNameEquals(value, resolution: resolution, fromPackage: fromPackage).predicate()),
        description: 'depend on no class with type name ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for dependency target type name rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassDependOnClassesThatTypeNameShouldRules on ClassShouldBuilder {
  /// Requires matching classes to depend on a class named [typeName].
  HeimdallRule<HeimdallDeclaration> dependOnClassesWithTypeName(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(_typeNameEquals(typeName, resolution: resolution, fromPackage: fromPackage).condition());
  }

  /// Requires matching classes to not depend on a class named [typeName].
  HeimdallRule<HeimdallDeclaration> notDependOnClassesWithTypeName(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(_typeNameEquals(typeName, resolution: resolution, fromPackage: fromPackage).condition(prohibited: true));
  }

  /// Requires matching classes to depend on every target type name in [typeNames].
  HeimdallRule<HeimdallDeclaration> dependOnAllClassesWithTypeName(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        typeList.map((value) => _typeNameEquals(value, resolution: resolution, fromPackage: fromPackage).condition()),
        description: 'depend on all classes with type name ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires matching classes to depend on at least one target type name in [typeNames].
  HeimdallRule<HeimdallDeclaration> dependOnAnyClassesWithTypeName(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        typeList.map((value) => _typeNameEquals(value, resolution: resolution, fromPackage: fromPackage).condition()),
        description: 'depend on any class with type name ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires matching classes to depend on none of [typeNames].
  HeimdallRule<HeimdallDeclaration> dependOnNoClassesWithTypeName(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        typeList.map((value) => _typeNameEquals(value, resolution: resolution, fromPackage: fromPackage).condition()),
        description: 'depend on no class with type name ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

TypeDependencyQuery _typeNameEquals(String typeName, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
  return TypeDependencyQuery(
    'equals $typeName',
    (value) => value == typeName,
    resolution,
    fromPackage,
  );
}
