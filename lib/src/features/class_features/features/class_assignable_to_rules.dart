import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';

/// Predicate-side DSL for exact assignability rules.
extension ClassAssignableToPredicateRules on ClassPredicateBuilder {
  /// Selects declarations assignable to [typeName].
  ClassPredicateBuilder areAssignableTo(String typeName) {
    return satisfy(classAssignableTo(typeName));
  }

  /// Selects declarations that are not assignable to [typeName].
  ClassPredicateBuilder areNotAssignableTo(String typeName) {
    return satisfy(negativeTypePredicate('are not assignable to $typeName', classAssignableTo(typeName)));
  }

  /// Selects declarations assignable to at least one type in [typeNames].
  ClassPredicateBuilder areAssignableToAnyOf(Iterable<String> typeNames) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        typeList.map(classAssignableTo),
        description: 'are assignable to any of ${typeList.join(', ')}',
      ),
    );
  }

  /// Selects declarations assignable to every type in [typeNames].
  ClassPredicateBuilder areAssignableToAllOf(Iterable<String> typeNames) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.allOf(
        typeList.map(classAssignableTo),
        description: 'are assignable to all of ${typeList.join(', ')}',
      ),
    );
  }

  /// Selects declarations assignable to none of [typeNames].
  ClassPredicateBuilder areAssignableToNoneOf(Iterable<String> typeNames) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        typeList.map(classAssignableTo),
        description: 'are assignable to none of ${typeList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for exact assignability rules.
extension ClassAssignableToShouldRules on ClassShouldBuilder {
  /// Requires matching classes to be assignable to [typeName].
  HeimdallRule<HeimdallDeclaration> beAssignableTo(String typeName) {
    return satisfy(_classShouldBeAssignableTo(typeName));
  }

  /// Requires matching classes to not be assignable to [typeName].
  HeimdallRule<HeimdallDeclaration> notBeAssignableTo(String typeName) {
    return satisfy(_classShouldBeAssignableTo(typeName, negated: true));
  }

  /// Requires matching classes to be assignable to at least one type in [typeNames].
  HeimdallRule<HeimdallDeclaration> beAssignableToAnyOf(
    Iterable<String> typeNames,
  ) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        typeList.map(_classShouldBeAssignableTo),
        description: 'be assignable to any of ${typeList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to be assignable to every type in [typeNames].
  HeimdallRule<HeimdallDeclaration> beAssignableToAllOf(
    Iterable<String> typeNames,
  ) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        typeList.map(_classShouldBeAssignableTo),
        description: 'be assignable to all of ${typeList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to be assignable to none of [typeNames].
  HeimdallRule<HeimdallDeclaration> beAssignableToNoneOf(
    Iterable<String> typeNames,
  ) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        typeList.map(_classShouldBeAssignableTo),
        description: 'be assignable to none of ${typeList.join(', ')}',
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldBeAssignableTo(
  String typeName, {
  bool negated = false,
}) => classTypeCondition(classAssignableTo(typeName), description: 'be assignable to $typeName', negated: negated);
