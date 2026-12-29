import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for exact class mixin rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension ClassMixinPredicateRules on ClassPredicateBuilder {
  /// Selects classes that mix in [typeName].
  ClassPredicateBuilder applyMixin(String typeName, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) =>
      satisfy(classMixesIn(typeName, resolution: resolution, fromPackage: fromPackage));

  /// Selects classes that do not mix in [typeName].
  ClassPredicateBuilder notApplyMixin(String typeName, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(
      negativeTypePredicate(
        relationshipDescription('not apply mixin $typeName', resolution, fromPackage),
        classMixesIn(typeName, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects classes that mix in at least one type in [typeNames].
  ClassPredicateBuilder applyMixinAnyOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        typeList.map((typeName) => classMixesIn(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('apply any mixin ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects classes that mix in every type in [typeNames].
  ClassPredicateBuilder applyMixinAllOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.allOf(
        typeList.map((typeName) => classMixesIn(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('mixin all of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects classes that mix in none of [typeNames].
  ClassPredicateBuilder applyMixinNoneOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        typeList.map((typeName) => classMixesIn(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('mixin none of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

/// Condition-side DSL for exact class mixin rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension ClassMixinShouldRules on ClassShouldBuilder {
  /// Requires matching classes to mix in [typeName].
  HeimdallRule<HeimdallDeclaration> applyMixin(String typeName, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(_classShouldMixin(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to not mix in [typeName].
  HeimdallRule<HeimdallDeclaration> notApplyMixin(String typeName, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(_classShouldMixin(typeName, resolution: resolution, fromPackage: fromPackage, negated: true));
  }

  /// Requires matching classes to mix in at least one type in [typeNames].
  HeimdallRule<HeimdallDeclaration> applyMixinAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        typeList.map((typeName) => _classShouldMixin(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('apply any mixin ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Requires matching classes to mix in every type in [typeNames].
  HeimdallRule<HeimdallDeclaration> applyMixinAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        typeList.map((typeName) => _classShouldMixin(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('mixin all of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Requires matching classes to mix in none of [typeNames].
  HeimdallRule<HeimdallDeclaration> applyMixinNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        typeList.map((typeName) => _classShouldMixin(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('mixin none of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldMixin(
  String typeName, {
  required TypeResolution resolution,
  required String? fromPackage,
  bool negated = false,
}) => classTypeCondition(
  classMixesIn(typeName, resolution: resolution, fromPackage: fromPackage),
  description: relationshipDescription('apply mixin $typeName', resolution, fromPackage),
  negated: negated,
);
