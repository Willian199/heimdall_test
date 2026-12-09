import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';

/// Predicate-side DSL for member name pattern rules.
extension MemberHaveNameMatchingPredicateRules on MemberPredicateBuilder {
  /// Selects members whose names match [pattern].
  MemberPredicateBuilder haveNameMatching(RegExp pattern) {
    return satisfy(_memberNameMatches(pattern));
  }

  /// Selects members that do not satisfy `haveNameMatching`.
  MemberPredicateBuilder notHaveNameMatching(RegExp pattern) {
    return satisfy(_memberDoesNotHaveNameMatching(pattern));
  }

  /// Selects members whose names match at least one pattern in [patterns].
  MemberPredicateBuilder haveNameMatchingAnyOf(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        patternList.map(_memberNameMatches),
        description: 'have name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects members whose names match every pattern in [patterns].
  MemberPredicateBuilder haveNameMatchingAllOf(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        patternList.map(_memberNameMatches),
        description: 'have name matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects members whose names match none of [patterns].
  MemberPredicateBuilder haveNameMatchingNoneOf(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        patternList.map(_memberNameMatches),
        description: 'have name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for member name pattern rules.
extension MemberHaveNameMatchingShouldRules on MemberShouldBuilder {
  /// Requires member names to match [pattern].
  HeimdallRule<HeimdallMember> haveNameMatching(RegExp pattern) {
    return satisfy(_memberShouldHaveNameMatching(pattern));
  }

  /// Requires members not to satisfy `haveNameMatching`.
  HeimdallRule<HeimdallMember> notHaveNameMatching(RegExp pattern) {
    return satisfy(_memberShouldNotHaveNameMatching(pattern));
  }

  /// Requires member names to match at least one pattern in [patterns].
  HeimdallRule<HeimdallMember> haveNameMatchingAnyOf(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        patternList.map(_memberShouldHaveNameMatching),
        description: 'have name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires member names to match every pattern in [patterns].
  HeimdallRule<HeimdallMember> haveNameMatchingAllOf(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        patternList.map(_memberShouldHaveNameMatching),
        description: 'have name matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires member names to match none of [patterns].
  HeimdallRule<HeimdallMember> haveNameMatchingNoneOf(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        patternList.map(_memberShouldHaveNameMatching),
        description: 'have name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberNameMatches(RegExp pattern) {
  return HeimdallPredicate(
    'have name matching ${pattern.displayPattern}',
    (item, _) => pattern.hasMatch(item.name),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldHaveNameMatching(RegExp pattern) {
  return HeimdallCondition('have name matching ${pattern.displayPattern}', (item, _) {
    final matches = pattern.hasMatch(item.name);
    final location = item.location;
    final findings = [
      if (matches)
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: item.line,
          column: location.columnNumber,
          message: '${item.ownerName}.${item.name} matches ${pattern.displayPattern}',
        )
      else
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: item.line,
          message: '${item.ownerName}.${item.name} should match ${pattern.displayPattern}',
        ),
    ];

    return HeimdallFindings(
      subject: item,
      passed: matches,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallMember> _memberShouldNotHaveNameMatching(RegExp pattern) {
  return prohibitedMemberCondition(
    'have name matching ${pattern.displayPattern}',
    (item, project) => pattern.hasMatch(item.name),
  );
}

HeimdallPredicate<HeimdallMember> _memberDoesNotHaveNameMatching(RegExp pattern) {
  return HeimdallPredicate(
    'not have name matching ${pattern.displayPattern}',
    (item, project) => !pattern.hasMatch(item.name),
  );
}
