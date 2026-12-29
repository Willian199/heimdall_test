import 'package:heimdall_test/heimdall_test.dart';

/// Predicate-side DSL for declaration path rules.
extension ClassResideInPathPredicateRules on ClassPredicateBuilder {
  /// Selects declarations whose relative path matches [pattern].
  ClassPredicateBuilder resideInPath(String pattern) {
    return satisfy(_classResideInPath(pattern));
  }

  /// Selects declarations that reside in at least one path matching [patterns].
  ClassPredicateBuilder resideInAnyPath(Iterable<String> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        patternList.map(_classResideInPath),
        description: 'reside in any path ${patternList.join(', ')}',
      ),
    );
  }

  /// Selects declarations that reside in every path matching [patterns].
  ClassPredicateBuilder resideInAllPaths(Iterable<String> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        patternList.map(_classResideInPath),
        description: 'reside in all paths ${patternList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for declaration path rules.
extension ClassResideInPathShouldRules on ClassShouldBuilder {
  /// Requires matching classes to reside in a path matching [pattern].
  HeimdallRule<HeimdallDeclaration> resideInPath(String pattern) {
    return satisfy(_classShouldResideInPath(pattern));
  }

  /// Requires matching classes to reside in at least one path matching [patterns].
  HeimdallRule<HeimdallDeclaration> resideInAnyPath(
    Iterable<String> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        patternList.map(_classShouldResideInPath),
        description: 'reside in any path ${patternList.join(', ')}',
        failureMessage: (item) => '${item.name} should reside in any path ${patternList.join(', ')} (actual: ${item.relativePath})',
      ),
    );
  }

  /// Requires matching classes to reside in every path matching [patterns].
  HeimdallRule<HeimdallDeclaration> resideInAllPaths(
    Iterable<String> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        patternList.map(_classShouldResideInPath),
        description: 'reside in all paths ${patternList.join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classResideInPath(String pattern) {
  return HeimdallPredicate(
    'reside in path $pattern',
    (item, project) => PathMatcher.pathMatches(item.relativePath, pattern),
  );
}

HeimdallCondition<HeimdallDeclaration> _classShouldResideInPath(
  String pattern,
) {
  return HeimdallCondition('reside in path $pattern', (item, project) {
    final findings = PathMatcher.pathMatches(item.relativePath, pattern)
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.name} should reside in path $pattern (actual: ${item.relativePath})',
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}
