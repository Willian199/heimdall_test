import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/heimdall_source_file_extension.dart';

/// Predicate-side DSL for factory constructor rules.
extension FileDeclareFactoryConstructorPredicateRules on FilePredicateBuilder {
  /// Selects files that declare a `factory` constructor.
  FilePredicateBuilder declareFactoryConstructor({String? className}) {
    return satisfy(_fileDeclaresFactoryConstructor(className: className));
  }

  /// Selects files that do not declare a `factory` constructor.
  FilePredicateBuilder notDeclareFactoryConstructor({String? className}) {
    return satisfy(
      _fileDoesNotDeclareFactoryConstructor(className: className),
    );
  }

  /// Selects files that declare a `factory` constructor for every class in [classNames].
  FilePredicateBuilder declareAllFactoryConstructors(
    Iterable<String> classNames,
  ) {
    final classList = classNames.toNonEmptyList('classNames');
    return satisfy(
      HeimdallPredicate.allOf(
        classList.map(
          (className) => _fileDeclaresFactoryConstructor(
            className: className,
          ),
        ),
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
        classList.map(
          (className) => _fileDeclaresFactoryConstructor(
            className: className,
          ),
        ),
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
        classList.map(
          (className) => _fileDeclaresFactoryConstructor(
            className: className,
          ),
        ),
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
    return satisfy(_fileShouldDeclareFactoryConstructor(className: className));
  }

  /// Requires matching files to not declare a `factory` constructor.
  HeimdallRule<HeimdallSourceFile> notDeclareFactoryConstructor({
    String? className,
  }) {
    return satisfy(
      _fileShouldNotDeclareFactoryConstructor(className: className),
    );
  }

  /// Requires matching files to declare a `factory` constructor for every class in [classNames].
  HeimdallRule<HeimdallSourceFile> declareAllFactoryConstructors(
    Iterable<String> classNames,
  ) {
    final classList = classNames.toNonEmptyList('classNames');
    return satisfy(
      HeimdallCondition.allOf(
        classList.map(
          (className) => _fileShouldDeclareFactoryConstructor(
            className: className,
          ),
        ),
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
        classList.map(
          (className) => _fileShouldDeclareFactoryConstructor(
            className: className,
          ),
        ),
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
        classList.map(
          (className) => _fileShouldDeclareFactoryConstructor(
            className: className,
          ),
        ),
        description: 'declare no factory constructors ${classList.join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallSourceFile> _fileDeclaresFactoryConstructor({
  String? className,
}) {
  return HeimdallPredicate(
    'declare factory constructor',
    (item, _) => item.constructorsForClass(className: className).any((constructor) => constructor.isFactory),
  );
}

HeimdallCondition<HeimdallSourceFile> _fileShouldDeclareFactoryConstructor({
  String? className,
}) {
  return HeimdallCondition('declare factory constructor${className == null ? '' : ' in $className'}', (item, _) {
    final hasConstructor = item.constructorsForClass(className: className).any((constructor) => constructor.isFactory);
    final findings = hasConstructor
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.absolutePath,
              message: 'does not declare a factory constructor${className == null ? '' : ' in $className'}',
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallPredicate<HeimdallSourceFile> _fileDoesNotDeclareFactoryConstructor({
  String? className,
}) {
  return HeimdallPredicate(
    'not declare factory constructor',
    (item, _) => !item.constructorsForClass(className: className).any((constructor) => constructor.isFactory),
  );
}

HeimdallCondition<HeimdallSourceFile> _fileShouldNotDeclareFactoryConstructor({
  String? className,
}) {
  return HeimdallCondition('not declare factory constructor', (item, _) {
    final findings = item
        .constructorsForClass(className: className)
        .where((constructor) => constructor.isFactory)
        .map(
          (constructor) => item.nodeFinding(constructor, 'declares forbidden factory constructor', offset: constructor.factoryKeyword?.offset),
        )
        .toList();
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}
