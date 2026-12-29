import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for exact class implementation rules.
/// [TypeResolution.hierarchy] follows parents of explicitly implemented types;
/// interfaces inherited only through a superclass require assignability rules.
extension ClassImplementPredicateRules on ClassPredicateBuilder {
  /// Selects classes that implement [typeName].
  ClassPredicateBuilder implement(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
    return satisfy(classImplements(typeName, resolution: resolution));
  }

  /// Selects classes that do not implement [typeName].
  ClassPredicateBuilder notImplement(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
    return satisfy(negativeTypePredicate('not implement $typeName', classImplements(typeName, resolution: resolution)));
  }

  /// Selects classes that implement at least one type in [typeNames].
  ClassPredicateBuilder implementAnyOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        typeList.map((typeName) => classImplements(typeName, resolution: resolution)),
        description: 'implement any of ${typeList.join(', ')}',
      ),
    );
  }

  /// Selects classes that implement every type in [typeNames].
  ClassPredicateBuilder implementAllOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.allOf(
        typeList.map((typeName) => classImplements(typeName, resolution: resolution)),
        description: 'implement all of ${typeList.join(', ')}',
      ),
    );
  }

  /// Selects classes that implement none of [typeNames].
  ClassPredicateBuilder implementNoneOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        typeList.map((typeName) => classImplements(typeName, resolution: resolution)),
        description: 'implement none of ${typeList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for exact class implementation rules.
extension ClassImplementShouldRules on ClassShouldBuilder {
  /// Requires matching classes to implement [typeName].
  HeimdallRule<HeimdallDeclaration> implement(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
    return satisfy(_classShouldImplement(typeName, resolution: resolution));
  }

  /// Requires matching classes to not implement [typeName].
  HeimdallRule<HeimdallDeclaration> notImplement(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
    return satisfy(_classShouldImplement(typeName, resolution: resolution, negated: true));
  }

  /// Requires matching classes to implement at least one type in [typeNames].
  HeimdallRule<HeimdallDeclaration> implementAnyOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        typeList.map((typeName) => _classShouldImplement(typeName, resolution: resolution)),
        description: 'implement any of ${typeList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to implement every type in [typeNames].
  HeimdallRule<HeimdallDeclaration> implementAllOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        typeList.map((typeName) => _classShouldImplement(typeName, resolution: resolution)),
        description: 'implement all of ${typeList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to implement none of [typeNames].
  HeimdallRule<HeimdallDeclaration> implementNoneOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        typeList.map((typeName) => _classShouldImplement(typeName, resolution: resolution)),
        description: 'implement none of ${typeList.join(', ')}',
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldImplement(
  String typeName, {
  required TypeResolution resolution,
  bool negated = false,
}) => classTypeCondition(classImplements(typeName, resolution: resolution), negated: negated);
