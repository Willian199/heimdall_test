import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for exact class mixin rules.
extension ClassMixinPredicateRules on ClassPredicateBuilder {
  /// Selects classes that mix in [typeName].
  ClassPredicateBuilder applyMixin(String typeName, {TypeResolution resolution = TypeResolution.direct}) =>
      satisfy(classMixesIn(typeName, resolution: resolution));

  /// Selects classes that do not mix in [typeName].
  ClassPredicateBuilder notApplyMixin(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
    return satisfy(negativeTypePredicate('not apply mixin $typeName', classMixesIn(typeName, resolution: resolution)));
  }

  /// Selects classes that mix in at least one type in [typeNames].
  ClassPredicateBuilder applyMixinAnyOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        typeList.map((typeName) => classMixesIn(typeName, resolution: resolution)),
        description: 'apply any mixin ${typeList.join(', ')}',
      ),
    );
  }

  /// Selects classes that mix in every type in [typeNames].
  ClassPredicateBuilder applyMixinAllOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.allOf(
        typeList.map((typeName) => classMixesIn(typeName, resolution: resolution)),
        description: 'mixin all of ${typeList.join(', ')}',
      ),
    );
  }

  /// Selects classes that mix in none of [typeNames].
  ClassPredicateBuilder applyMixinNoneOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        typeList.map((typeName) => classMixesIn(typeName, resolution: resolution)),
        description: 'mixin none of ${typeList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for exact class mixin rules.
extension ClassMixinShouldRules on ClassShouldBuilder {
  /// Requires matching classes to mix in [typeName].
  HeimdallRule<HeimdallDeclaration> applyMixin(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
    return satisfy(_classShouldMixin(typeName, resolution: resolution));
  }

  /// Requires matching classes to not mix in [typeName].
  HeimdallRule<HeimdallDeclaration> notApplyMixin(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
    return satisfy(_classShouldMixin(typeName, resolution: resolution, negated: true));
  }

  /// Requires matching classes to mix in at least one type in [typeNames].
  HeimdallRule<HeimdallDeclaration> applyMixinAnyOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        typeList.map((typeName) => _classShouldMixin(typeName, resolution: resolution)),
        description: 'apply any mixin ${typeList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to mix in every type in [typeNames].
  HeimdallRule<HeimdallDeclaration> applyMixinAllOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        typeList.map((typeName) => _classShouldMixin(typeName, resolution: resolution)),
        description: 'mixin all of ${typeList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to mix in none of [typeNames].
  HeimdallRule<HeimdallDeclaration> applyMixinNoneOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        typeList.map((typeName) => _classShouldMixin(typeName, resolution: resolution)),
        description: 'mixin none of ${typeList.join(', ')}',
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldMixin(
  String typeName, {
  required TypeResolution resolution,
  bool negated = false,
}) => classTypeCondition(
  classMixesIn(typeName, resolution: resolution),
  description: 'apply mixin $typeName',
  negated: negated,
);
