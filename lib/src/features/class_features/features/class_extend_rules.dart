import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for class inheritance rules.
/// Exact rules require a written superclass. [TypeResolution.hierarchy] also
/// follows that superclass's parents, without borrowing another initial clause.
extension ClassExtendPredicateRules on ClassPredicateBuilder {
  /// Selects classes that extend [typeName].
  ClassPredicateBuilder extend(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
    return satisfy(classExtends(typeName, resolution: resolution));
  }

  /// Selects classes that do not extend [typeName].
  ClassPredicateBuilder notExtend(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
    return satisfy(negativeTypePredicate('not extend $typeName', classExtends(typeName, resolution: resolution)));
  }

  /// Selects classes that extend at least one type in [typeNames].
  ClassPredicateBuilder extendAnyOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        typeList.map((typeName) => classExtends(typeName, resolution: resolution)),
        description: 'extend any of ${typeList.join(', ')}',
      ),
    );
  }

  /// Selects classes that extend every type in [typeNames].
  ClassPredicateBuilder extendAllOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.allOf(
        typeList.map((typeName) => classExtends(typeName, resolution: resolution)),
        description: 'extend all of ${typeList.join(', ')}',
      ),
    );
  }

  /// Selects classes that extend none of [typeNames].
  ClassPredicateBuilder extendNoneOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        typeList.map((typeName) => classExtends(typeName, resolution: resolution)),
        description: 'extend none of ${typeList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for class inheritance rules.
/// Exact rules default to [TypeResolution.direct]. Hierarchy navigation still
/// requires the subject's own written superclass.
extension ClassExtendShouldRules on ClassShouldBuilder {
  /// Requires matching classes to extend [typeName].
  HeimdallRule<HeimdallDeclaration> extend(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
    return satisfy(_classShouldExtend(typeName, resolution: resolution));
  }

  /// Requires matching classes to not extend [typeName].
  HeimdallRule<HeimdallDeclaration> notExtend(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
    return satisfy(_classShouldExtend(typeName, resolution: resolution, negated: true));
  }

  /// Requires matching classes to extend at least one type in [typeNames].
  HeimdallRule<HeimdallDeclaration> extendAnyOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        typeList.map((typeName) => _classShouldExtend(typeName, resolution: resolution)),
        description: 'extend any of ${typeList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to extend every type in [typeNames].
  HeimdallRule<HeimdallDeclaration> extendAllOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        typeList.map((typeName) => _classShouldExtend(typeName, resolution: resolution)),
        description: 'extend all of ${typeList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to extend none of [typeNames].
  HeimdallRule<HeimdallDeclaration> extendNoneOf(Iterable<String> typeNames, {TypeResolution resolution = TypeResolution.direct}) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        typeList.map((typeName) => _classShouldExtend(typeName, resolution: resolution)),
        description: 'extend none of ${typeList.join(', ')}',
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldExtend(
  String typeName, {
  required TypeResolution resolution,
  bool negated = false,
}) => classTypeCondition(classExtends(typeName, resolution: resolution), negated: negated);
