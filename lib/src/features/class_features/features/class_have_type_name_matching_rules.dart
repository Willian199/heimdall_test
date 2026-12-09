import 'package:heimdall_test/heimdall_test.dart';

/// Predicate-side DSL for class type name regex rules.
extension ClassHaveTypeNameMatchingPredicateRules on ClassPredicateBuilder {
  /// Selects declarations whose names match [regex].
  ClassPredicateBuilder haveTypeNameMatching(RegExp regex) {
    return satisfy(HeimdallPredicate('have type name matching ${regex.pattern}', (item, project) => regex.hasMatch(item.name)));
  }

  /// Selects declarations whose names do not match [regex].
  ClassPredicateBuilder notHaveTypeNameMatching(RegExp regex) {
    return satisfy(HeimdallPredicate('not have type name matching ${regex.pattern}', (item, project) => !regex.hasMatch(item.name)));
  }

  /// Selects declarations whose names match at least one regex in [patterns].
  ClassPredicateBuilder haveTypeNameMatchingAnyOf(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        patternList.map(
          (pattern) => HeimdallPredicate<HeimdallDeclaration>(
            'have type name matching ${pattern.displayPattern}',
            (item, project) => pattern.hasMatch(item.name),
          ),
        ),
        description: 'have type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects declarations whose names match every regex in [patterns].
  ClassPredicateBuilder haveTypeNameMatchingAllOf(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        patternList.map(
          (pattern) => HeimdallPredicate<HeimdallDeclaration>(
            'have type name matching ${pattern.displayPattern}',
            (item, project) => pattern.hasMatch(item.name),
          ),
        ),
        description: 'have type name matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects declarations whose names match none of [patterns].
  ClassPredicateBuilder haveTypeNameMatchingNoneOf(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        patternList.map(
          (pattern) => HeimdallPredicate<HeimdallDeclaration>(
            'have type name matching ${pattern.displayPattern}',
            (item, project) => pattern.hasMatch(item.name),
          ),
        ),
        description: 'have type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for class type name regex rules.
extension ClassHaveTypeNameMatchingShouldRules on ClassShouldBuilder {
  /// Requires matching class type names to match [regex].
  HeimdallRule<HeimdallDeclaration> haveTypeNameMatching(RegExp regex) {
    return satisfy(_classShouldHaveTypeNameMatching(regex));
  }

  /// Requires matching class type names to not match [regex].
  HeimdallRule<HeimdallDeclaration> notHaveTypeNameMatching(RegExp regex) {
    return satisfy(_classShouldNotHaveTypeNameMatching(regex));
  }

  /// Requires matching class type names to match at least one regex in [patterns].
  HeimdallRule<HeimdallDeclaration> haveTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        patternList.map(_classShouldHaveTypeNameMatching),
        description: 'have type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires matching class type names to match every regex in [patterns].
  HeimdallRule<HeimdallDeclaration> haveTypeNameMatchingAllOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        patternList.map(_classShouldHaveTypeNameMatching),
        description: 'have type name matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires matching class type names to match none of [patterns].
  HeimdallRule<HeimdallDeclaration> haveTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        patternList.map(_classShouldHaveTypeNameMatching),
        description: 'have type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldHaveTypeNameMatching(
  RegExp pattern,
) {
  return HeimdallCondition('have type name matching ${pattern.displayPattern}', (item, project) {
    final matches = pattern.hasMatch(item.name);
    final location = matches ? item.sourceLocationAt(item.node.nameOffset) : null;
    final findings = [
      if (location != null)
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: location.line,
          column: location.column,
          message: '${item.name} matches ${pattern.displayPattern}',
        )
      else
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: item.line,
          message: '${item.name} should match ${pattern.displayPattern}',
        ),
    ];
    return HeimdallFindings(
      subject: item,
      passed: matches,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallDeclaration> _classShouldNotHaveTypeNameMatching(
  RegExp pattern,
) {
  return HeimdallCondition('not have type name matching ${pattern.displayPattern}', (item, project) {
    final matches = pattern.hasMatch(item.name);
    final location = matches ? item.sourceLocationAt(item.node.nameOffset) : null;
    final findings = [
      if (location != null)
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: location.line,
          column: location.column,
          message: '${item.name} has prohibited type name matching ${pattern.displayPattern}',
        ),
    ];

    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}
