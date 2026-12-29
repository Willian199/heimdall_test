import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for exact class implementation rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
/// [TypeResolution.hierarchy] follows parents of explicitly implemented types;
/// interfaces inherited only through a superclass require assignability rules.
extension ClassImplementPredicateRules on ClassPredicateBuilder {
  /// Selects classes that implement [typeName].
  ClassPredicateBuilder implement(String typeName, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(classImplements(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects classes that do not implement [typeName].
  ClassPredicateBuilder notImplement(String typeName, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(
      negativeTypePredicate(
        relationshipDescription('not implement $typeName', resolution, fromPackage),
        classImplements(typeName, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects classes that implement at least one type in [typeNames].
  ClassPredicateBuilder implementAnyOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        typeList.map((typeName) => classImplements(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement any of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects classes that implement every type in [typeNames].
  ClassPredicateBuilder implementAllOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.allOf(
        typeList.map((typeName) => classImplements(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement all of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects classes that implement none of [typeNames].
  ClassPredicateBuilder implementNoneOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        typeList.map((typeName) => classImplements(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement none of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

/// Condition-side DSL for exact class implementation rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension ClassImplementShouldRules on ClassShouldBuilder {
  /// Requires matching classes to implement [typeName].
  HeimdallRule<HeimdallDeclaration> implement(String typeName, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(_classShouldImplement(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to not implement [typeName].
  HeimdallRule<HeimdallDeclaration> notImplement(String typeName, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(_classShouldImplement(typeName, resolution: resolution, fromPackage: fromPackage, negated: true));
  }

  /// Requires matching classes to implement at least one type in [typeNames].
  HeimdallRule<HeimdallDeclaration> implementAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        typeList.map((typeName) => _classShouldImplement(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement any of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Requires matching classes to implement every type in [typeNames].
  HeimdallRule<HeimdallDeclaration> implementAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        typeList.map((typeName) => _classShouldImplement(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement all of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Requires matching classes to implement none of [typeNames].
  HeimdallRule<HeimdallDeclaration> implementNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        typeList.map((typeName) => _classShouldImplement(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement none of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldImplement(
  String typeName, {
  required TypeResolution resolution,
  required String? fromPackage,
  bool negated = false,
}) => classTypeCondition(
  classImplements(typeName, resolution: resolution, fromPackage: fromPackage),
  negated: negated,
);
