import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/constructor_rule.dart';

/// Predicate-side DSL for declared constructor rules.
extension ClassDeclareConstructorPredicateRules on ClassPredicateBuilder {
  /// Selects classes that declare a constructor named [name].
  ClassPredicateBuilder declareConstructor({String name = 'new'}) {
    return satisfy(ConstructorRule.named(name).classPredicate());
  }

  /// Selects classes that do not declare a constructor named [name].
  ClassPredicateBuilder notDeclareConstructor({String name = 'new'}) {
    return satisfy(ConstructorRule.named(name).classPredicate(prohibited: true));
  }

  /// Selects classes that declare every constructor in [names].
  ClassPredicateBuilder declareAllConstructors(Iterable<String> names) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallPredicate.allOf(
        nameList.map((name) => ConstructorRule.named(name).classPredicate()),
        description: 'declare all constructors ${nameList.join(', ')}',
      ),
    );
  }

  /// Selects classes that declare at least one constructor in [names].
  ClassPredicateBuilder declareAnyConstructor(Iterable<String> names) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallPredicate.anyOf(
        nameList.map((name) => ConstructorRule.named(name).classPredicate()),
        description: 'declare any constructor ${nameList.join(', ')}',
      ),
    );
  }

  /// Selects classes that declare none of the constructors in [names].
  ClassPredicateBuilder declareNoConstructors(Iterable<String> names) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallPredicate.noneOf(
        nameList.map((name) => ConstructorRule.named(name).classPredicate()),
        description: 'declare no constructors ${nameList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for declared constructor rules.
extension ClassDeclareConstructorShouldRules on ClassShouldBuilder {
  /// Requires matching classes to declare a constructor named [name].
  HeimdallRule<HeimdallDeclaration> declareConstructor({
    String name = 'new',
  }) {
    return satisfy(ConstructorRule.named(name).classCondition());
  }

  /// Requires matching classes to not declare a constructor named [name].
  HeimdallRule<HeimdallDeclaration> notDeclareConstructor({
    String name = 'new',
  }) {
    return satisfy(ConstructorRule.named(name).classCondition(prohibited: true));
  }

  /// Requires matching classes to declare every constructor in [names].
  HeimdallRule<HeimdallDeclaration> declareAllConstructors(
    Iterable<String> names,
  ) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallCondition.allOf(
        nameList.map((name) => ConstructorRule.named(name).classCondition()),
        description: 'declare all constructors ${nameList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to declare at least one constructor in [names].
  HeimdallRule<HeimdallDeclaration> declareAnyConstructor(
    Iterable<String> names,
  ) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallCondition.anyOf(
        nameList.map((name) => ConstructorRule.named(name).classCondition()),
        description: 'declare any constructor ${nameList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to declare none of the constructors in [names].
  HeimdallRule<HeimdallDeclaration> declareNoConstructors(
    Iterable<String> names,
  ) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallCondition.noneOf(
        nameList.map((name) => ConstructorRule.named(name).classCondition()),
        description: 'declare no constructors ${nameList.join(', ')}',
      ),
    );
  }
}
