import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/annotation_extension.dart';

/// Predicate-side DSL for annotation type name regex rules.
extension ClassAnnotatedWithTypeNameMatchingPredicateRules on ClassPredicateBuilder {
  /// Selects declarations annotated with a type name matching [pattern].
  ClassPredicateBuilder areAnnotatedWithTypeNameMatching(RegExp pattern) {
    return satisfy(_classAnnotatedWithTypeNameMatching(pattern));
  }

  /// Selects declarations not annotated with a type name matching [pattern].
  ClassPredicateBuilder areNotAnnotatedWithTypeNameMatching(RegExp pattern) {
    return satisfy(
      HeimdallPredicate(
        'are not annotated with type name matching ${pattern.displayPattern}',
        (item, project) => !item.annotationNodes.expand((node) => node.typeNames(project, item.node)).any(pattern.hasMatch),
      ),
    );
  }

  /// Selects declarations annotated with a type name matching at least one regex in [patterns].
  ClassPredicateBuilder areAnnotatedWithTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        patternList.map(_classAnnotatedWithTypeNameMatching),
        description: 'are annotated with type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects declarations annotated with type names matching every regex in [patterns].
  ClassPredicateBuilder areAnnotatedWithTypeNameMatchingAllOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        patternList.map(_classAnnotatedWithTypeNameMatching),
        description: 'are annotated with type names matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects declarations annotated with no name matching [patterns].
  ClassPredicateBuilder areAnnotatedWithTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        patternList.map(_classAnnotatedWithTypeNameMatching),
        description: 'are annotated with type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for annotation type name regex rules.
extension ClassAnnotatedWithTypeNameMatchingShouldRules on ClassShouldBuilder {
  /// Requires matching classes to be annotated with a type name matching [pattern].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithTypeNameMatching(
    RegExp pattern,
  ) {
    return satisfy(_classShouldBeAnnotatedWithTypeNameMatching(pattern));
  }

  /// Requires matching classes to not be annotated with a type name matching [pattern].
  HeimdallRule<HeimdallDeclaration> notBeAnnotatedWithTypeNameMatching(
    RegExp pattern,
  ) {
    return satisfy(_classShouldNotBeAnnotatedWithTypeNameMatching(pattern));
  }

  /// Requires matching classes to be annotated with a type name matching at least one regex in [patterns].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        patternList.map(_classShouldBeAnnotatedWithTypeNameMatching),
        description: 'be annotated with type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires matching classes to be annotated with type names matching every regex in [patterns].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithTypeNameMatchingAllOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        patternList.map(_classShouldBeAnnotatedWithTypeNameMatching),
        description: 'be annotated with type names matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires matching classes to be annotated with no name matching [patterns].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        patternList.map(_classShouldBeAnnotatedWithTypeNameMatching),
        description: 'be annotated with type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classAnnotatedWithTypeNameMatching(
  RegExp pattern,
) {
  return HeimdallPredicate(
    'are annotated with type name matching ${pattern.displayPattern}',
    (item, project) => item.annotationNodes.expand((node) => node.typeNames(project, item.node)).any(pattern.hasMatch),
  );
}

HeimdallCondition<HeimdallDeclaration> _classShouldBeAnnotatedWithTypeNameMatching(
  RegExp pattern,
) {
  return HeimdallCondition('be annotated with type name matching ${pattern.displayPattern}', (
    item,
    project,
  ) {
    final matchingAnnotation = _matchingAnnotations(item, pattern, project).firstOrNull;
    final findings = <HeimdallValidationInfo>[];
    if (matchingAnnotation != null) {
      final location = item.sourceLocationAt(matchingAnnotation.offset);
      findings.add(
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: location.line,
          column: location.column,
          message: '${item.name} is annotated with type name matching ${pattern.displayPattern}',
        ),
      );
    } else {
      findings.add(
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: item.line,
          message: '${item.name} is not annotated with a type name matching ${pattern.displayPattern}',
        ),
      );
    }
    return HeimdallFindings(
      subject: item,
      passed: matchingAnnotation != null,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallDeclaration> _classShouldNotBeAnnotatedWithTypeNameMatching(
  RegExp pattern,
) {
  return HeimdallCondition('not be annotated with type name matching ${pattern.displayPattern}', (
    item,
    project,
  ) {
    final findings = _matchingAnnotations(item, pattern, project).map(
      (match) {
        final location = item.sourceLocationAt(match.offset);
        return HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: location.line,
          column: location.column,
          message: '${item.name} is annotated with prohibited annotation matching ${pattern.displayPattern}',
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

Iterable<Annotation> _matchingAnnotations(
  HeimdallDeclaration item,
  RegExp pattern,
  HeimdallProject project,
) {
  return item.annotationNodes.where((annotation) => annotation.typeNames(project, item.node).any(pattern.hasMatch));
}
