import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_dependency_rule_helpers.dart';

/// Predicate-side DSL for dependency target type name regex rules.
extension ClassDependOnClassesThatTypeNameMatchingPredicateRules on ClassPredicateBuilder {
  /// Selects declarations that depend on a class whose type name matches [pattern].
  ClassPredicateBuilder dependOnClassesWithTypeNameMatching(RegExp pattern) {
    return satisfy(classDependsOnTarget(_targetTypeNameMatches(pattern)));
  }

  /// Selects declarations that do not depend on a class whose type name matches [pattern].
  ClassPredicateBuilder notDependOnClassesWithTypeNameMatching(RegExp pattern) {
    return satisfy(classDoesNotDependOnTarget(_targetTypeNameMatches(pattern)));
  }

  /// Selects declarations that depend on every target pattern in [patterns].
  ClassPredicateBuilder dependOnAllClassesWithTypeNameMatching(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        patternList.map(_targetTypeNameMatches).map(classDependsOnTarget),
        description: 'depend on all classes with type name matching ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects declarations that depend on at least one target pattern in [patterns].
  ClassPredicateBuilder dependOnAnyClassesWithTypeNameMatching(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        patternList.map(_targetTypeNameMatches).map(classDependsOnTarget),
        description: 'depend on any class with type name matching ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects declarations that depend on none of [patterns].
  ClassPredicateBuilder dependOnNoClassesWithTypeNameMatching(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        patternList.map(_targetTypeNameMatches).map(classDependsOnTarget),
        description: 'depend on no class with type name matching ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for dependency target type name regex rules.
extension ClassDependOnClassesThatTypeNameMatchingShouldRules on ClassShouldBuilder {
  /// Requires matching classes to depend on a class whose type name matches [pattern].
  HeimdallRule<HeimdallDeclaration> dependOnClassesWithTypeNameMatching(
    RegExp pattern,
  ) {
    return satisfy(_classShouldDependOnTarget(_targetTypeNameMatches(pattern)));
  }

  /// Requires matching classes to not depend on a class whose type name matches [pattern].
  HeimdallRule<HeimdallDeclaration> notDependOnClassesWithTypeNameMatching(
    RegExp pattern,
  ) {
    return satisfy(_classShouldNotDependOnTarget(_targetTypeNameMatches(pattern)));
  }

  /// Requires matching classes to depend on every target pattern in [patterns].
  HeimdallRule<HeimdallDeclaration> dependOnAllClassesWithTypeNameMatching(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        patternList.map(_targetTypeNameMatches).map(_classShouldDependOnTarget),
        description: 'depend on all classes with type name matching ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires matching classes to depend on at least one target pattern in [patterns].
  HeimdallRule<HeimdallDeclaration> dependOnAnyClassesWithTypeNameMatching(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        patternList.map(_targetTypeNameMatches).map(_classShouldDependOnTarget),
        description: 'depend on any class with type name matching ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires matching classes to depend on none of [patterns].
  HeimdallRule<HeimdallDeclaration> dependOnNoClassesWithTypeNameMatching(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        patternList.map(_targetTypeNameMatches).map(_classShouldDependOnTarget),
        description: 'depend on no class with type name matching ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldDependOnTarget(
  HeimdallPredicate<HeimdallDeclaration> targetPredicate,
) {
  return HeimdallCondition('depend on classes with type name that ${targetPredicate.description}', (item, project) {
    final dependency = DeclarationDependencyProcessor.declarationDependenciesFrom(
      item,
      project,
    ).where((dependency) => targetPredicate.test(dependency.target, project)).firstOrNull;
    final location = dependency == null ? null : item.sourceLocationAt(dependency.directive.offset);
    final findings = [
      if (dependency != null && location != null)
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: location.line,
          column: location.column,
          message: '${item.name} depends on matching ${dependency.target.name}',
        )
      else
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: item.line,
          message: '${item.name} does not depend on a matching class',
        ),
    ];

    return HeimdallFindings(
      subject: item,
      passed: dependency != null,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallDeclaration> _classShouldNotDependOnTarget(
  HeimdallPredicate<HeimdallDeclaration> targetPredicate,
) {
  return HeimdallCondition('not depend on classes with type name that ${targetPredicate.description}', (item, project) {
    final findings = DeclarationDependencyProcessor.declarationDependenciesFrom(item, project)
        .where((dependency) => targetPredicate.test(dependency.target, project))
        .map((
          dependency,
        ) {
          final location = item.sourceLocationAt(dependency.directive.offset);
          return HeimdallValidationInfo(
            filePath: item.sourcePath,
            line: location.line,
            column: location.column,
            message: '${item.name} depends on forbidden ${dependency.target.name}',
          );
        })
        .toList();

    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallPredicate<HeimdallDeclaration> _targetTypeNameMatches(
  RegExp pattern,
) {
  return HeimdallPredicate(
    'matches ${pattern.displayPattern}',
    (item, project) => pattern.hasMatch(item.name),
  );
}
