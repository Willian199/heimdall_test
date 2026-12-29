import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/constructor_rule.dart';

/// Predicate-side DSL for factory constructor rules.
extension FileDeclareFactoryConstructorPredicateRules on FilePredicateBuilder {
  /// Selects files that declare a `factory` constructor.
  FilePredicateBuilder declareFactoryConstructor({String? className}) {
    return satisfy(ConstructorRule.factory().filePredicate(className: className));
  }

  /// Selects files that do not declare a `factory` constructor.
  FilePredicateBuilder notDeclareFactoryConstructor({String? className}) {
    return satisfy(ConstructorRule.factory().filePredicate(className: className, prohibited: true));
  }

  /// Selects files that declare a `factory` constructor for every class in [classNames].
  FilePredicateBuilder declareAllFactoryConstructors(
    Iterable<String> classNames,
  ) {
    final classList = classNames.toNonEmptyList('classNames');
    return satisfy(
      HeimdallPredicate.allOf(
        classList.map((className) => ConstructorRule.factory().filePredicate(className: className)),
        description: 'declare all factory constructors ${classList.join(', ')}',
      ),
    );
  }

  /// Selects files that declare a `factory` constructor for at least one class in [classNames].
  FilePredicateBuilder declareAnyFactoryConstructor(
    Iterable<String> classNames,
  ) {
    final classList = classNames.toNonEmptyList('classNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        classList.map((className) => ConstructorRule.factory().filePredicate(className: className)),
        description: 'declare a factory constructor in any of ${classList.join(', ')}',
      ),
    );
  }

  /// Selects files that declare a `factory` constructor for none of [classNames].
  FilePredicateBuilder declareNoFactoryConstructors(
    Iterable<String> classNames,
  ) {
    final classList = classNames.toNonEmptyList('classNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        classList.map((className) => ConstructorRule.factory().filePredicate(className: className)),
        description: 'declare no factory constructors ${classList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for factory constructor rules.
extension FileDeclareFactoryConstructorShouldRules on FileShouldBuilder {
  /// Requires matching files to declare a `factory` constructor.
  HeimdallRule<HeimdallSourceFile> declareFactoryConstructor({
    String? className,
  }) {
    return satisfy(ConstructorRule.factory().fileCondition(className: className));
  }

  /// Requires matching files to not declare a `factory` constructor.
  HeimdallRule<HeimdallSourceFile> notDeclareFactoryConstructor({
    String? className,
  }) {
    return satisfy(ConstructorRule.factory().fileCondition(className: className, prohibited: true));
  }

  /// Requires matching files to declare a `factory` constructor for every class in [classNames].
  HeimdallRule<HeimdallSourceFile> declareAllFactoryConstructors(
    Iterable<String> classNames,
  ) {
    final classList = classNames.toNonEmptyList('classNames');
    return satisfy(
      HeimdallCondition.allOf(
        classList.map((className) => ConstructorRule.factory().fileCondition(className: className)),
        description: 'declare all factory constructors ${classList.join(', ')}',
      ),
    );
  }

  /// Requires matching files to declare a `factory` constructor for at least one class in [classNames].
  HeimdallRule<HeimdallSourceFile> declareAnyFactoryConstructor(
    Iterable<String> classNames,
  ) {
    final classList = classNames.toNonEmptyList('classNames');
    return satisfy(
      HeimdallCondition.anyOf(
        classList.map((className) => ConstructorRule.factory().fileCondition(className: className)),
        description: 'declare a factory constructor in any of ${classList.join(', ')}',
      ),
    );
  }

  /// Requires matching files to declare a `factory` constructor for none of [classNames].
  HeimdallRule<HeimdallSourceFile> declareNoFactoryConstructors(
    Iterable<String> classNames,
  ) {
    final classList = classNames.toNonEmptyList('classNames');
    return satisfy(
      HeimdallCondition.noneOf(
        classList.map((className) => ConstructorRule.factory().fileCondition(className: className)),
        description: 'declare no factory constructors ${classList.join(', ')}',
      ),
    );
  }
}
