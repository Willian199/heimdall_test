import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for exact assignability rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassAssignableToPredicateRules on ClassPredicateBuilder {
  /// Selects declarations assignable to [typeName].
  ClassPredicateBuilder areAssignableTo(String typeName, {TypeResolution resolution = TypeResolution.hierarchy, String? fromPackage}) {
    return satisfy(classAssignableTo(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects declarations that are not assignable to [typeName].
  ClassPredicateBuilder areNotAssignableTo(String typeName, {TypeResolution resolution = TypeResolution.hierarchy, String? fromPackage}) {
    return satisfy(
      negativeTypePredicate(
        'are not assignable to $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
        classAssignableTo(typeName, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects declarations assignable to at least one type in [typeNames].
  ClassPredicateBuilder areAssignableToAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        typeList.map((value) => classAssignableTo(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are assignable to any of ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects declarations assignable to every type in [typeNames].
  ClassPredicateBuilder areAssignableToAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.allOf(
        typeList.map((value) => classAssignableTo(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are assignable to all of ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects declarations assignable to none of [typeNames].
  ClassPredicateBuilder areAssignableToNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        typeList.map((value) => classAssignableTo(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are assignable to none of ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for exact assignability rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassAssignableToShouldRules on ClassShouldBuilder {
  /// Requires matching classes to be assignable to [typeName].
  HeimdallRule<HeimdallDeclaration> beAssignableTo(String typeName, {TypeResolution resolution = TypeResolution.hierarchy, String? fromPackage}) {
    return satisfy(_classShouldBeAssignableTo(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to not be assignable to [typeName].
  HeimdallRule<HeimdallDeclaration> notBeAssignableTo(String typeName, {TypeResolution resolution = TypeResolution.hierarchy, String? fromPackage}) {
    return satisfy(_classShouldBeAssignableTo(typeName, negated: true, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to be assignable to at least one type in [typeNames].
  HeimdallRule<HeimdallDeclaration> beAssignableToAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        typeList.map((value) => _classShouldBeAssignableTo(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be assignable to any of ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires matching classes to be assignable to every type in [typeNames].
  HeimdallRule<HeimdallDeclaration> beAssignableToAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        typeList.map((value) => _classShouldBeAssignableTo(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be assignable to all of ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires matching classes to be assignable to none of [typeNames].
  HeimdallRule<HeimdallDeclaration> beAssignableToNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        typeList.map((value) => _classShouldBeAssignableTo(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be assignable to none of ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldBeAssignableTo(
  String typeName, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
  bool negated = false,
}) => classTypeCondition(
  classAssignableTo(typeName, resolution: resolution, fromPackage: fromPackage),
  description: 'be assignable to $typeName'.withPackageOrigin(fromPackage, resolution: resolution),
  negated: negated,
);
