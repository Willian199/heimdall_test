import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/relationships/compilation_unit_member_extension.dart';

/// Predicate-side DSL for implemented type regex rules.
extension ClassImplementTypeNameMatchingPredicateRules on ClassPredicateBuilder {
  /// Selects classes that implement a type whose name matches [pattern].
  ClassPredicateBuilder implementTypeNameMatching(RegExp pattern) {
    return satisfy(_classImplementsTypeNameMatching(pattern));
  }

  /// Selects classes that do not implement a type whose name matches [pattern].
  ClassPredicateBuilder notImplementTypeNameMatching(RegExp pattern) {
    return satisfy(_classDoesNotImplementTypeNameMatching(pattern));
  }

  /// Selects classes that implement a type name matching at least one regex in [patterns].
  ClassPredicateBuilder implementTypeNameMatchingAnyOf(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        patternList.map(_classImplementsTypeNameMatching),
        description: 'implement type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects classes that implement types matching every regex in [patterns].
  ClassPredicateBuilder implementTypeNameMatchingAllOf(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        patternList.map(_classImplementsTypeNameMatching),
        description: 'implement types matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects classes that implement no type name matching [patterns].
  ClassPredicateBuilder implementTypeNameMatchingNoneOf(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        patternList.map(_classImplementsTypeNameMatching),
        description: 'implement type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for implemented type regex rules.
extension ClassImplementTypeNameMatchingShouldRules on ClassShouldBuilder {
  /// Requires matching classes to implement a type whose type matches [pattern].
  HeimdallRule<HeimdallDeclaration> implementTypeNameMatching(RegExp pattern) {
    return satisfy(_classShouldImplementTypeNameMatching(pattern));
  }

  /// Requires matching classes to not implement a type whose name matches [pattern].
  HeimdallRule<HeimdallDeclaration> notImplementTypeNameMatching(RegExp pattern) {
    return satisfy(_classShouldNotImplementTypeNameMatching(pattern));
  }

  /// Requires matching classes to implement a type name matching at least one regex in [patterns].
  HeimdallRule<HeimdallDeclaration> implementTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        patternList.map(_classShouldImplementTypeNameMatching),
        description: 'implement type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires matching classes to implement types matching every regex in [patterns].
  HeimdallRule<HeimdallDeclaration> implementTypeNameMatchingAllOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        patternList.map(_classShouldImplementTypeNameMatching),
        description: 'implement type name matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires matching classes to implement no type name matching [patterns].
  HeimdallRule<HeimdallDeclaration> implementTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        patternList.map(_classShouldImplementTypeNameMatching),
        description: 'implement type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classImplementsTypeNameMatching(
  RegExp pattern,
) {
  return HeimdallPredicate(
    'implement type name matching ${pattern.displayPattern}',
    (item, project) => item.node.implementsTypeNamedWhere(project, (typeName) => pattern.hasMatch(typeName)),
  );
}

HeimdallPredicate<HeimdallDeclaration> _classDoesNotImplementTypeNameMatching(
  RegExp pattern,
) {
  return HeimdallPredicate(
    'not implement type name matching ${pattern.displayPattern}',
    (item, project) => !item.node.implementsTypeNamedWhere(project, (typeName) => pattern.hasMatch(typeName)),
  );
}

HeimdallCondition<HeimdallDeclaration> _classShouldImplementTypeNameMatching(
  RegExp pattern,
) {
  return HeimdallCondition('implement type name matching ${pattern.displayPattern}', (
    item,
    project,
  ) {
    final matches = item.node.implementsTypeNamedWhere(project, (typeName) => pattern.hasMatch(typeName));
    final findings = [
      if (matches)
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: item.line,
          message: '${item.name} implements a type name matching ${pattern.displayPattern}',
        )
      else
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: item.line,
          message: '${item.name} should implement a type name matching ${pattern.displayPattern}',
        ),
    ];

    return HeimdallFindings(
      subject: item,
      passed: matches,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallDeclaration> _classShouldNotImplementTypeNameMatching(
  RegExp pattern,
) {
  return HeimdallCondition('not implement type name matching ${pattern.displayPattern}', (
    item,
    project,
  ) {
    final matches = item.node.implementsTypeNamedWhere(project, (typeName) => pattern.hasMatch(typeName));
    final findings = [
      if (matches)
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: item.line,
          message: '${item.name} should not implement a type name matching ${pattern.displayPattern}',
        ),
    ];

    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}
