import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/constructor_rule.dart';

/// Predicate-side DSL for factory constructor rules.
extension ClassDeclareFactoryConstructorPredicateRules on ClassPredicateBuilder {
  /// Selects classes that declare a `factory` constructor named [name].
  ///
  /// Defaults to `new`, the unnamed default constructor.
  ClassPredicateBuilder declareFactoryConstructor({String name = 'new'}) {
    return satisfy(ConstructorRule.factory(name).classPredicate());
  }

  /// Selects classes that do not declare a `factory` constructor named [name].
  ClassPredicateBuilder notDeclareFactoryConstructor({String name = 'new'}) {
    return satisfy(ConstructorRule.factory(name).classPredicate(prohibited: true));
  }

  /// Selects classes that declare every `factory` constructor in [names].
  ClassPredicateBuilder declareAllFactoryConstructors(Iterable<String> names) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallPredicate.allOf(
        nameList.map((name) => ConstructorRule.factory(name).classPredicate()),
        description: 'declare all factory constructors ${nameList.join(', ')}',
      ),
    );
  }

  /// Selects classes that declare at least one `factory` constructor in [names].
  ClassPredicateBuilder declareAnyFactoryConstructor(Iterable<String> names) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallPredicate.anyOf(
        nameList.map((name) => ConstructorRule.factory(name).classPredicate()),
        description: 'declare any factory constructor ${nameList.join(', ')}',
      ),
    );
  }

  /// Selects classes that declare none of the `factory` constructors in [names].
  ClassPredicateBuilder declareNoFactoryConstructors(Iterable<String> names) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallPredicate.noneOf(
        nameList.map((name) => ConstructorRule.factory(name).classPredicate()),
        description: 'declare no factory constructors ${nameList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for factory constructor rules.
extension ClassDeclareFactoryConstructorShouldRules on ClassShouldBuilder {
  /// Requires matching classes to declare a `factory` constructor named [name].
  ///
  /// Defaults to `new`, the unnamed default constructor.
  HeimdallRule<HeimdallDeclaration> declareFactoryConstructor({
    String name = 'new',
  }) {
    return satisfy(ConstructorRule.factory(name).classCondition());
  }

  /// Requires matching classes to not declare a `factory` constructor named [name].
  HeimdallRule<HeimdallDeclaration> notDeclareFactoryConstructor({
    String name = 'new',
  }) {
    return satisfy(ConstructorRule.factory(name).classCondition(prohibited: true));
  }

  /// Requires matching classes to declare every `factory` constructor in [names].
  HeimdallRule<HeimdallDeclaration> declareAllFactoryConstructors(
    Iterable<String> names,
  ) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallCondition.allOf(
        nameList.map((name) => ConstructorRule.factory(name).classCondition()),
        description: 'declare all factory constructors ${nameList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to declare at least one `factory` constructor in [names].
  HeimdallRule<HeimdallDeclaration> declareAnyFactoryConstructor(
    Iterable<String> names,
  ) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallCondition.anyOf(
        nameList.map((name) => ConstructorRule.factory(name).classCondition()),
        description: 'declare any factory constructor ${nameList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to declare none of the `factory` constructors in [names].
  HeimdallRule<HeimdallDeclaration> declareNoFactoryConstructors(
    Iterable<String> names,
  ) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallCondition.noneOf(
        nameList.map((name) => ConstructorRule.factory(name).classCondition()),
        description: 'declare no factory constructors ${nameList.join(', ')}',
      ),
    );
  }
}
