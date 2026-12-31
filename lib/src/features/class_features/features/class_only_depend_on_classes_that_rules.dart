import 'package:heimdall_test/heimdall_test.dart';

/// Predicate-side DSL for exclusive class declaration dependency rules.
///
/// Positive exclusive rules require at least one dependency. Their inverse
/// accepts declarations with no dependencies.
extension ClassOnlyDependOnClassesThatPredicateRules on ClassPredicateBuilder {
  /// Selects declarations whose dependency targets all match [targetPredicate].
  ClassPredicateBuilder onlyDependOnClassesThat(
    HeimdallPredicate<HeimdallDeclaration> targetPredicate,
  ) {
    return satisfy(_classOnlyDependsOnClassesThat(targetPredicate));
  }

  /// Selects declarations with no dependencies or a dependency outside [targetPredicate].
  ClassPredicateBuilder notOnlyDependOnClassesThat(
    HeimdallPredicate<HeimdallDeclaration> targetPredicate,
  ) {
    return satisfy(_classDoesNotOnlyDependOnClassesThat(targetPredicate));
  }

  /// Selects declarations whose dependency targets all match every predicate group in [targetPredicates].
  ClassPredicateBuilder onlyDependOnClassesMatchingAllOf(
    Iterable<HeimdallPredicate<HeimdallDeclaration>> targetPredicates,
  ) {
    final predicateList = targetPredicates.toNonEmptyList('targetPredicates');
    return satisfy(
      HeimdallPredicate.allOf(
        predicateList.map(_classOnlyDependsOnClassesThat),
        description: 'only depend on all classes that ${predicateList.map((predicate) => predicate.description).join(', ')}',
      ),
    );
  }

  /// Selects declarations whose dependency targets all match at least one predicate in [targetPredicates].
  ClassPredicateBuilder onlyDependOnClassesMatchingAnyOf(
    Iterable<HeimdallPredicate<HeimdallDeclaration>> targetPredicates,
  ) {
    final predicateList = targetPredicates.toNonEmptyList('targetPredicates');
    final description = 'only depend on any classes that ${_predicateDescriptions(predicateList)}';
    return satisfy(
      _classOnlyDependsOnClassesThat(
        HeimdallPredicate.anyOf(
          predicateList,
          description: 'any of ${_predicateDescriptions(predicateList)}',
        ),
        description: description,
      ),
    );
  }

  /// Selects declarations whose dependency targets all match none of [targetPredicates].
  ClassPredicateBuilder onlyDependOnClassesMatchingNoneOf(
    Iterable<HeimdallPredicate<HeimdallDeclaration>> targetPredicates,
  ) {
    final predicateList = targetPredicates.toNonEmptyList('targetPredicates');
    return satisfy(
      _classOnlyDependsOnClassesThat(
        _noTargetPredicate(predicateList),
        description: 'only depend on no classes that ${_predicateDescriptions(predicateList)}',
      ),
    );
  }
}

/// Condition-side DSL for exclusive class declaration dependency rules.
///
/// Positive exclusive rules require at least one dependency.
extension ClassOnlyDependOnClassesThatShouldRules on ClassShouldBuilder {
  /// Requires every dependency target to match [targetPredicate].
  HeimdallRule<HeimdallDeclaration> onlyDependOnClassesThat(
    HeimdallPredicate<HeimdallDeclaration> targetPredicate,
  ) {
    return satisfy(_classShouldOnlyDependOnClassesThat(targetPredicate));
  }

  /// Requires no dependencies or at least one dependency outside [targetPredicate].
  HeimdallRule<HeimdallDeclaration> notOnlyDependOnClassesThat(
    HeimdallPredicate<HeimdallDeclaration> targetPredicate,
  ) {
    return satisfy(_classShouldNotOnlyDependOnClassesThat(targetPredicate));
  }

  /// Requires every dependency target to match every predicate group in [targetPredicates].
  HeimdallRule<HeimdallDeclaration> onlyDependOnClassesMatchingAllOf(
    Iterable<HeimdallPredicate<HeimdallDeclaration>> targetPredicates,
  ) {
    final predicateList = targetPredicates.toNonEmptyList('targetPredicates');
    return satisfy(
      HeimdallCondition.allOf(
        predicateList.map(_classShouldOnlyDependOnClassesThat),
        description: 'only depend on all classes that ${predicateList.map((predicate) => predicate.description).join(', ')}',
      ),
    );
  }

  /// Requires every dependency target to match at least one predicate in [targetPredicates].
  HeimdallRule<HeimdallDeclaration> onlyDependOnClassesMatchingAnyOf(
    Iterable<HeimdallPredicate<HeimdallDeclaration>> targetPredicates,
  ) {
    final predicateList = targetPredicates.toNonEmptyList('targetPredicates');
    final description = 'only depend on any classes that ${_predicateDescriptions(predicateList)}';
    return satisfy(
      HeimdallCondition.anyOf(
        [
          _classShouldOnlyDependOnClassesThat(
            HeimdallPredicate.anyOf(
              predicateList,
              description: 'any of ${_predicateDescriptions(predicateList)}',
            ),
            description: description,
          ),
        ],
        description: description,
      ),
    );
  }

  /// Requires every dependency target to match none of [targetPredicates].
  HeimdallRule<HeimdallDeclaration> onlyDependOnClassesMatchingNoneOf(
    Iterable<HeimdallPredicate<HeimdallDeclaration>> targetPredicates,
  ) {
    final predicateList = targetPredicates.toNonEmptyList('targetPredicates');
    return satisfy(
      _classShouldOnlyDependOnClassesThat(
        _noTargetPredicate(predicateList),
        description: 'only depend on no classes that ${_predicateDescriptions(predicateList)}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classOnlyDependsOnClassesThat(
  HeimdallPredicate<HeimdallDeclaration> targetPredicate, {
  String? description,
}) {
  return HeimdallPredicate(
    description ?? 'only depend on classes that ${targetPredicate.description}',
    (item, project) {
      final targets = DeclarationDependencyProcessor.targetDeclarations(item, project);
      return targets.isNotEmpty && targets.every((target) => targetPredicate.test(target, project));
    },
  );
}

HeimdallPredicate<HeimdallDeclaration> _classDoesNotOnlyDependOnClassesThat(
  HeimdallPredicate<HeimdallDeclaration> targetPredicate,
) {
  return HeimdallPredicate(
    'not only depend on classes that ${targetPredicate.description}',
    (item, project) {
      final targets = DeclarationDependencyProcessor.targetDeclarations(item, project);
      return targets.isEmpty || targets.any((target) => !targetPredicate.test(target, project));
    },
  );
}

HeimdallCondition<HeimdallDeclaration> _classShouldOnlyDependOnClassesThat(
  HeimdallPredicate<HeimdallDeclaration> targetPredicate, {
  String? description,
}) {
  final desc = description ?? 'only depend on classes that ${targetPredicate.description}';
  return HeimdallCondition(desc, (item, project) {
    final targets = DeclarationDependencyProcessor.targetDeclarations(item, project);
    final findings = targets.isEmpty
        ? [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.name} does not depend on any class',
            ),
          ]
        : targets
              .where((target) => !targetPredicate.test(target, project))
              .map(
                (target) => HeimdallValidationInfo(
                  filePath: item.sourcePath,
                  line: item.line,
                  message: '${item.name} depends on disallowed ${target.name}',
                ),
              )
              .toList();
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallDeclaration> _classShouldNotOnlyDependOnClassesThat(
  HeimdallPredicate<HeimdallDeclaration> targetPredicate,
) {
  return HeimdallCondition('not only depend on classes that ${targetPredicate.description}', (item, project) {
    final targets = DeclarationDependencyProcessor.targetDeclarations(item, project);
    final findings = targets.isEmpty || targets.any((target) => !targetPredicate.test(target, project))
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.name} only depends on matching classes',
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallPredicate<HeimdallDeclaration> _noTargetPredicate(
  List<HeimdallPredicate<HeimdallDeclaration>> predicates,
) {
  return HeimdallPredicate.noneOf(
    predicates,
    description: 'none of ${_predicateDescriptions(predicates)}',
  );
}

String _predicateDescriptions(
  Iterable<HeimdallPredicate<HeimdallDeclaration>> predicates,
) {
  return predicates.map((predicate) => predicate.description).join(', ');
}
