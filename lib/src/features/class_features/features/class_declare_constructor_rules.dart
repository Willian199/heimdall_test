import 'package:heimdall_test/heimdall_test.dart';

/// Predicate-side DSL for declared constructor rules.
extension ClassDeclareConstructorPredicateRules on ClassPredicateBuilder {
  /// Selects classes that declare a constructor named [name].
  ClassPredicateBuilder declareConstructor({String name = 'new'}) {
    return satisfy(_classDeclaresConstructor(name: name));
  }

  /// Selects classes that do not declare a constructor named [name].
  ClassPredicateBuilder notDeclareConstructor({String name = 'new'}) {
    return satisfy(
      HeimdallPredicate(
        'not declare constructor $name',
        (item, project) => !_declaresConstructor(item, name),
      ),
    );
  }

  /// Selects classes that declare every constructor in [names].
  ClassPredicateBuilder declareAllConstructors(Iterable<String> names) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallPredicate.allOf(
        nameList.map((name) => _classDeclaresConstructor(name: name)),
        description: 'declare all constructors ${nameList.join(', ')}',
      ),
    );
  }

  /// Selects classes that declare at least one constructor in [names].
  ClassPredicateBuilder declareAnyConstructor(Iterable<String> names) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallPredicate.anyOf(
        nameList.map((name) => _classDeclaresConstructor(name: name)),
        description: 'declare any constructor ${nameList.join(', ')}',
      ),
    );
  }

  /// Selects classes that declare none of the constructors in [names].
  ClassPredicateBuilder declareNoConstructors(Iterable<String> names) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallPredicate.noneOf(
        nameList.map((name) => _classDeclaresConstructor(name: name)),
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
    return satisfy(_classShouldDeclareConstructor(name: name));
  }

  /// Requires matching classes to not declare a constructor named [name].
  HeimdallRule<HeimdallDeclaration> notDeclareConstructor({
    String name = 'new',
  }) {
    return satisfy(_classShouldNotDeclareConstructor(name: name));
  }

  /// Requires matching classes to declare every constructor in [names].
  HeimdallRule<HeimdallDeclaration> declareAllConstructors(
    Iterable<String> names,
  ) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallCondition.allOf(
        nameList.map((name) => _classShouldDeclareConstructor(name: name)),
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
        nameList.map((name) => _classShouldDeclareConstructor(name: name)),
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
        nameList.map((name) => _classShouldDeclareConstructor(name: name)),
        description: 'declare no constructors ${nameList.join(', ')}',
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldDeclareConstructor({
  String name = 'new',
}) {
  return HeimdallCondition('declare constructor $name', (item, project) {
    final findings = _declaresConstructor(item, name)
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.name} does not declare constructor $name',
            ),
          ];

    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallDeclaration> _classShouldNotDeclareConstructor({
  String name = 'new',
}) {
  return HeimdallCondition('not declare constructor $name', (item, project) {
    final findings = _matchingConstructors(item, name).map(
      (constructor) {
        final location = constructor.nameLocation;
        return HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: location.line,
          column: location.column,
          message: '${item.name} declares prohibited constructor $name',
        );
      },
    ).toList();

    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallPredicate<HeimdallDeclaration> _classDeclaresConstructor({
  String name = 'new',
}) {
  return HeimdallPredicate(
    'declare constructor $name',
    (item, project) => _declaresConstructor(item, name),
  );
}

bool _declaresConstructor(HeimdallDeclaration item, String name) {
  if (item.node is ExtensionTypeDeclaration &&
      ((item.node as ExtensionTypeDeclaration).extensionTypePrimaryConstructor.constructorName?.name.lexeme ?? 'new') == name) {
    return true;
  }

  return item.constructors.any(
    (constructor) => (constructor as ClassMember).name == name,
  );
}

Iterable<ConstructorDeclaration> _matchingConstructors(
  HeimdallDeclaration item,
  String name,
) {
  return item.constructors.where(
    (constructor) => (constructor as ClassMember).name == name,
  );
}
