import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for class inheritance rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
/// Exact rules require a written superclass. [TypeResolution.hierarchy] also
/// follows that superclass's parents, without borrowing another initial clause.
extension ClassExtendPredicateRules on ClassPredicateBuilder {
  /// Selects classes that extend [typeName].
  ClassPredicateBuilder extend(String typeName, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(classExtends(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects classes that do not extend [typeName].
  ClassPredicateBuilder notExtend(String typeName, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(
      negativeTypePredicate(
        relationshipDescription('not extend $typeName', resolution, fromPackage),
        classExtends(typeName, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects classes that extend at least one type in [typeNames].
  ClassPredicateBuilder extendAnyOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        typeList.map((typeName) => classExtends(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('extend any of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects classes that extend every type in [typeNames].
  ClassPredicateBuilder extendAllOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.allOf(
        typeList.map((typeName) => classExtends(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('extend all of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects classes that extend none of [typeNames].
  ClassPredicateBuilder extendNoneOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        typeList.map((typeName) => classExtends(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('extend none of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

/// Condition-side DSL for class inheritance rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
/// Exact rules default to [TypeResolution.direct]. Hierarchy navigation still
/// requires the subject's own written superclass.
extension ClassExtendShouldRules on ClassShouldBuilder {
  /// Requires matching classes to extend [typeName].
  HeimdallRule<HeimdallDeclaration> extend(String typeName, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(_classShouldExtend(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to not extend [typeName].
  HeimdallRule<HeimdallDeclaration> notExtend(String typeName, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(_classShouldExtend(typeName, resolution: resolution, fromPackage: fromPackage, negated: true));
  }

  /// Requires matching classes to extend at least one type in [typeNames].
  HeimdallRule<HeimdallDeclaration> extendAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        typeList.map((typeName) => _classShouldExtend(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('extend any of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Requires matching classes to extend every type in [typeNames].
  HeimdallRule<HeimdallDeclaration> extendAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        typeList.map((typeName) => _classShouldExtend(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('extend all of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Requires matching classes to extend none of [typeNames].
  HeimdallRule<HeimdallDeclaration> extendNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        typeList.map((typeName) => _classShouldExtend(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('extend none of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldExtend(
  String typeName, {
  required TypeResolution resolution,
  required String? fromPackage,
  bool negated = false,
}) => classTypeCondition(
  classExtends(typeName, resolution: resolution, fromPackage: fromPackage),
  negated: negated,
);
