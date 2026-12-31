import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/constructor_rule.dart';

/// Predicate-side DSL for const constructor rules.
extension ClassDeclareConstConstructorPredicateRules on ClassPredicateBuilder {
  /// Selects classes that declare a `const` constructor named [name].
  ///
  /// Defaults to `new`, the unnamed default constructor.
  ClassPredicateBuilder declareConstConstructor({String name = 'new'}) {
    return satisfy(ConstructorRule.constant(name).classPredicate());
  }

  /// Selects classes that do not declare a `const` constructor named [name].
  ClassPredicateBuilder notDeclareConstConstructor({String name = 'new'}) {
    return satisfy(ConstructorRule.constant(name).classPredicate(prohibited: true));
  }

  /// Selects classes that declare every `const` constructor in [names].
  ClassPredicateBuilder declareAllConstConstructors(Iterable<String> names) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallPredicate.allOf(
        nameList.map((name) => ConstructorRule.constant(name).classPredicate()),
        description: 'declare all const constructors ${nameList.join(', ')}',
      ),
    );
  }

  /// Selects classes that declare at least one `const` constructor in [names].
  ClassPredicateBuilder declareAnyConstConstructor(Iterable<String> names) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallPredicate.anyOf(
        nameList.map((name) => ConstructorRule.constant(name).classPredicate()),
        description: 'declare any const constructor ${nameList.join(', ')}',
      ),
    );
  }

  /// Selects classes that declare none of the `const` constructors in [names].
  ClassPredicateBuilder declareNoConstConstructors(Iterable<String> names) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallPredicate.noneOf(
        nameList.map((name) => ConstructorRule.constant(name).classPredicate()),
        description: 'declare no const constructors ${nameList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for const constructor rules.
extension ClassDeclareConstConstructorShouldRules on ClassShouldBuilder {
  /// Requires matching classes to declare a `const` constructor named [name].
  ///
  /// Defaults to `new`, the unnamed default constructor.
  HeimdallRule<HeimdallDeclaration> declareConstConstructor({
    String name = 'new',
  }) {
    return satisfy(ConstructorRule.constant(name).classCondition());
  }

  /// Requires matching classes to not declare a `const` constructor named [name].
  HeimdallRule<HeimdallDeclaration> notDeclareConstConstructor({
    String name = 'new',
  }) {
    return satisfy(ConstructorRule.constant(name).classCondition(prohibited: true));
  }

  /// Requires matching classes to declare every `const` constructor in [names].
  HeimdallRule<HeimdallDeclaration> declareAllConstConstructors(
    Iterable<String> names,
  ) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallCondition.allOf(
        nameList.map((name) => ConstructorRule.constant(name).classCondition()),
        description: 'declare all const constructors ${nameList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to declare at least one `const` constructor in [names].
  HeimdallRule<HeimdallDeclaration> declareAnyConstConstructor(
    Iterable<String> names,
  ) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallCondition.anyOf(
        nameList.map((name) => ConstructorRule.constant(name).classCondition()),
        description: 'declare any const constructor ${nameList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to declare none of the `const` constructors in [names].
  HeimdallRule<HeimdallDeclaration> declareNoConstConstructors(
    Iterable<String> names,
  ) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallCondition.noneOf(
        nameList.map((name) => ConstructorRule.constant(name).classCondition()),
        description: 'declare no const constructors ${nameList.join(', ')}',
      ),
    );
  }
}
