import 'package:heimdall_test/heimdall_test.dart';

/// Predicate-side DSL for member source path rules.
extension MemberResideInPathPredicateRules on MemberPredicateBuilder {
  /// Selects members whose relative source path matches [pattern].
  MemberPredicateBuilder resideInPath(String pattern) => satisfy(_memberResideInPath(pattern));

  /// Selects members that reside in at least one path matching [patterns].
  MemberPredicateBuilder resideInAnyPath(Iterable<String> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(HeimdallPredicate.anyOf(patternList.map(_memberResideInPath), description: 'reside in any path ${patternList.join(', ')}'));
  }

  /// Selects members that reside in every path matching [patterns].
  MemberPredicateBuilder resideInAllPaths(Iterable<String> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(HeimdallPredicate.allOf(patternList.map(_memberResideInPath), description: 'reside in all paths ${patternList.join(', ')}'));
  }
}

/// Condition-side DSL for member source path rules.
extension MemberResideInPathShouldRules on MemberShouldBuilder {
  /// Requires members to reside in a path matching [pattern].
  HeimdallRule<HeimdallMember> resideInPath(String pattern) => satisfy(_memberShouldResideInPath(pattern));

  /// Requires members to reside in at least one path matching [patterns].
  HeimdallRule<HeimdallMember> resideInAnyPath(Iterable<String> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        patternList.map(_memberShouldResideInPath),
        description: 'reside in any path ${patternList.join(', ')}',
        failureMessage: (item) => '${item.ownerName}.${item.name} should reside in any path ${patternList.join(', ')} (actual: ${item.relativePath})',
      ),
    );
  }

  /// Requires members to reside in every path matching [patterns].
  HeimdallRule<HeimdallMember> resideInAllPaths(Iterable<String> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(HeimdallCondition.allOf(patternList.map(_memberShouldResideInPath), description: 'reside in all paths ${patternList.join(', ')}'));
  }
}

HeimdallPredicate<HeimdallMember> _memberResideInPath(String pattern) {
  return HeimdallPredicate('reside in path $pattern', (item, _) => PathMatcher.pathMatches(item.relativePath, pattern));
}

HeimdallCondition<HeimdallMember> _memberShouldResideInPath(String pattern) {
  return HeimdallCondition('reside in path $pattern', (item, _) {
    final findings = PathMatcher.pathMatches(item.relativePath, pattern)
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.ownerName}.${item.name} should reside in path $pattern (actual: ${item.relativePath})',
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}
