import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/constructor_rule.dart';

/// Predicate-side DSL for const constructor rules.
extension FileDeclareConstConstructorPredicateRules on FilePredicateBuilder {
  /// Selects files that declare a `const` constructor.
  FilePredicateBuilder declareConstConstructor({String? className}) {
    return satisfy(ConstructorRule.constant().filePredicate(className: className));
  }

  /// Selects files that do not declare a `const` constructor.
  FilePredicateBuilder notDeclareConstConstructor({String? className}) {
    return satisfy(ConstructorRule.constant().filePredicate(className: className, prohibited: true));
  }

  /// Selects files that declare a `const` constructor for every class in [classNames].
  FilePredicateBuilder declareAllConstConstructors(
    Iterable<String> classNames,
  ) {
    final classList = classNames.toNonEmptyList('classNames');
    return satisfy(
      HeimdallPredicate.allOf(
        classList.map((className) => ConstructorRule.constant().filePredicate(className: className)),
        description: 'declare all const constructors ${classList.join(', ')}',
      ),
    );
  }

  /// Selects files that declare a `const` constructor for at least one class in [classNames].
  FilePredicateBuilder declareAnyConstConstructor(
    Iterable<String> classNames,
  ) {
    final classList = classNames.toNonEmptyList('classNames');
    return satisfy(
      HeimdallPredicate.anyOf(
        classList.map((className) => ConstructorRule.constant().filePredicate(className: className)),
        description: 'declare a const constructor in any of ${classList.join(', ')}',
      ),
    );
  }

  /// Selects files that declare a `const` constructor for none of [classNames].
  FilePredicateBuilder declareNoConstConstructors(
    Iterable<String> classNames,
  ) {
    final classList = classNames.toNonEmptyList('classNames');
    return satisfy(
      HeimdallPredicate.noneOf(
        classList.map((className) => ConstructorRule.constant().filePredicate(className: className)),
        description: 'declare no const constructors ${classList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for const constructor rules.
extension FileDeclareConstConstructorShouldRules on FileShouldBuilder {
  /// Requires matching files to declare a `const` constructor.
  HeimdallRule<HeimdallSourceFile> declareConstConstructor({
    String? className,
  }) {
    return satisfy(ConstructorRule.constant().fileCondition(className: className));
  }

  /// Requires matching files to not declare a `const` constructor.
  HeimdallRule<HeimdallSourceFile> notDeclareConstConstructor({
    String? className,
  }) {
    return satisfy(ConstructorRule.constant().fileCondition(className: className, prohibited: true));
  }

  /// Requires matching files to declare a `const` constructor for every class in [classNames].
  HeimdallRule<HeimdallSourceFile> declareAllConstConstructors(
    Iterable<String> classNames,
  ) {
    final classList = classNames.toNonEmptyList('classNames');
    return satisfy(
      HeimdallCondition.allOf(
        classList.map((className) => ConstructorRule.constant().fileCondition(className: className)),
        description: 'declare all const constructors ${classList.join(', ')}',
      ),
    );
  }

  /// Requires matching files to declare a `const` constructor for at least one class in [classNames].
  HeimdallRule<HeimdallSourceFile> declareAnyConstConstructor(
    Iterable<String> classNames,
  ) {
    final classList = classNames.toNonEmptyList('classNames');
    return satisfy(
      HeimdallCondition.anyOf(
        classList.map((className) => ConstructorRule.constant().fileCondition(className: className)),
        description: 'declare a const constructor in any of ${classList.join(', ')}',
      ),
    );
  }

  /// Requires matching files to declare a `const` constructor for none of [classNames].
  HeimdallRule<HeimdallSourceFile> declareNoConstConstructors(
    Iterable<String> classNames,
  ) {
    final classList = classNames.toNonEmptyList('classNames');
    return satisfy(
      HeimdallCondition.noneOf(
        classList.map((className) => ConstructorRule.constant().fileCondition(className: className)),
        description: 'declare no const constructors ${classList.join(', ')}',
      ),
    );
  }
}
