import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/relationships/compilation_unit_member_extension.dart';

/// Predicate-side DSL for mixin type regex rules.
extension ClassMixinTypeNameMatchingPredicateRules on ClassPredicateBuilder {
  /// Selects classes that mix in a type whose name matches [pattern].
  ClassPredicateBuilder applyMixinTypeNameMatching(RegExp pattern) {
    return satisfy(_classMixesInTypeNameMatching(pattern));
  }

  /// Selects classes that do not mix in a type whose name matches [pattern].
  ClassPredicateBuilder notApplyMixinTypeNameMatching(RegExp pattern) {
    return satisfy(_classDoesNotMixinTypeNameMatching(pattern));
  }

  /// Selects classes that mix in a type name matching at least one regex in [patterns].
  ClassPredicateBuilder applyMixinTypeNameMatchingAnyOf(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        patternList.map(_classMixesInTypeNameMatching),
        description: 'apply a mixin with type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects classes that mix in types matching every regex in [patterns].
  ClassPredicateBuilder applyMixinTypeNameMatchingAllOf(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        patternList.map(_classMixesInTypeNameMatching),
        description: 'mixin types matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects classes that mix in no type name matching [patterns].
  ClassPredicateBuilder applyMixinTypeNameMatchingNoneOf(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        patternList.map(_classMixesInTypeNameMatching),
        description: 'apply a mixin with type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for mixin type regex rules.
extension ClassMixinTypeNameMatchingShouldRules on ClassShouldBuilder {
  /// Requires matching classes to mix in a type whose name matches [pattern].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameMatching(RegExp pattern) {
    return satisfy(_classShouldMixinTypeNameMatching(pattern));
  }

  /// Requires matching classes to not mix in a type whose name matches [pattern].
  HeimdallRule<HeimdallDeclaration> notApplyMixinTypeNameMatching(RegExp pattern) {
    return satisfy(_classShouldNotMixinTypeNameMatching(pattern));
  }

  /// Requires matching classes to mix in a type name matching at least one regex in [patterns].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        patternList.map(_classShouldMixinTypeNameMatching),
        description: 'apply a mixin with type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires matching classes to mix in types matching every regex in [patterns].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameMatchingAllOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        patternList.map(_classShouldMixinTypeNameMatching),
        description: 'mixin types matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires matching classes to mix in no type name matching [patterns].
  HeimdallRule<HeimdallDeclaration> applyMixinTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        patternList.map(_classShouldMixinTypeNameMatching),
        description: 'apply a mixin with type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classMixesInTypeNameMatching(
  RegExp pattern,
) {
  return HeimdallPredicate(
    'apply a mixin with type name matching ${pattern.displayPattern}',
    (item, project) => item.node.mixesInTypeNamedWhere(project, (typeName) => pattern.hasMatch(typeName)),
  );
}

HeimdallPredicate<HeimdallDeclaration> _classDoesNotMixinTypeNameMatching(
  RegExp pattern,
) {
  return HeimdallPredicate(
    'not apply a mixin with type name matching ${pattern.displayPattern}',
    (item, project) => !item.node.mixesInTypeNamedWhere(project, (typeName) => pattern.hasMatch(typeName)),
  );
}

HeimdallCondition<HeimdallDeclaration> _classShouldMixinTypeNameMatching(
  RegExp pattern,
) {
  return HeimdallCondition('apply a mixin with type name matching ${pattern.displayPattern}', (
    item,
    project,
  ) {
    final matches = item.node.mixesInTypeNamedWhere(project, (typeName) => pattern.hasMatch(typeName));
    final findings = [
      if (matches)
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: item.line,
          message: '${item.name} applies a mixin with type name matching ${pattern.displayPattern}',
        )
      else
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: item.line,
          message: '${item.name} should apply a mixin with type name matching ${pattern.displayPattern}',
        ),
    ];

    return HeimdallFindings(
      subject: item,
      passed: matches,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallDeclaration> _classShouldNotMixinTypeNameMatching(
  RegExp pattern,
) {
  return HeimdallCondition('not apply a mixin with type name matching ${pattern.displayPattern}', (
    item,
    project,
  ) {
    final matches = item.node.mixesInTypeNamedWhere(project, (typeName) => pattern.hasMatch(typeName));
    final findings = [
      if (matches)
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: item.line,
          message: '${item.name} should not apply a mixin with type name matching ${pattern.displayPattern}',
        ),
    ];

    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}
