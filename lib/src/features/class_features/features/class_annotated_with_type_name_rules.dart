import 'package:heimdall_test/heimdall_test.dart';

/// Predicate-side DSL for exact class annotation rules.
extension ClassAnnotatedWithPredicateRules on ClassPredicateBuilder {
  /// Selects declarations annotated with [annotation].
  ClassPredicateBuilder areAnnotatedWith(String annotation) {
    return satisfy(_classAnnotatedWith(annotation));
  }

  /// Selects declarations not annotated with [annotation].
  ClassPredicateBuilder areNotAnnotatedWith(String annotation) {
    return satisfy(
      HeimdallPredicate(
        'are not annotated with $annotation',
        (item, project) => !item.annotations.contains(annotation),
      ),
    );
  }

  /// Selects declarations annotated with at least one annotation in [annotations].
  ClassPredicateBuilder areAnnotatedWithAnyOf(Iterable<String> annotations) {
    final annotationList = annotations.toNonEmptyList('annotations');
    return satisfy(
      HeimdallPredicate.anyOf(
        annotationList.map(_classAnnotatedWith),
        description: 'are annotated with any of ${annotationList.join(', ')}',
      ),
    );
  }

  /// Selects declarations annotated with every annotation in [annotations].
  ClassPredicateBuilder areAnnotatedWithAllOf(Iterable<String> annotations) {
    final annotationList = annotations.toNonEmptyList('annotations');
    return satisfy(
      HeimdallPredicate.allOf(
        annotationList.map(_classAnnotatedWith),
        description: 'are annotated with all of ${annotationList.join(', ')}',
      ),
    );
  }

  /// Selects declarations annotated with none of [annotations].
  ClassPredicateBuilder areAnnotatedWithNoneOf(Iterable<String> annotations) {
    final annotationList = annotations.toNonEmptyList('annotations');
    return satisfy(
      HeimdallPredicate.noneOf(
        annotationList.map(_classAnnotatedWith),
        description: 'are annotated with none of ${annotationList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for exact class annotation rules.
extension ClassAnnotatedWithShouldRules on ClassShouldBuilder {
  /// Requires matching classes to be annotated with [annotation].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWith(String annotation) {
    return satisfy(_classShouldBeAnnotatedWith(annotation));
  }

  /// Requires matching classes to not be annotated with [annotation].
  HeimdallRule<HeimdallDeclaration> notBeAnnotatedWith(String annotation) {
    return satisfy(_classShouldNotBeAnnotatedWith(annotation));
  }

  /// Requires matching classes to be annotated with at least one annotation in [annotations].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithAnyOf(
    Iterable<String> annotations,
  ) {
    final annotationList = annotations.toNonEmptyList('annotations');
    return satisfy(
      HeimdallCondition.anyOf(
        annotationList.map(_classShouldBeAnnotatedWith),
        description: 'be annotated with any of ${annotationList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to be annotated with every annotation in [annotations].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithAllOf(
    Iterable<String> annotations,
  ) {
    final annotationList = annotations.toNonEmptyList('annotations');
    return satisfy(
      HeimdallCondition.allOf(
        annotationList.map(_classShouldBeAnnotatedWith),
        description: 'be annotated with all of ${annotationList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to be annotated with none of [annotations].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithNoneOf(
    Iterable<String> annotations,
  ) {
    final annotationList = annotations.toNonEmptyList('annotations');
    return satisfy(
      HeimdallCondition.noneOf(
        annotationList.map(_classShouldBeAnnotatedWith),
        description: 'be annotated with none of ${annotationList.join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classAnnotatedWith(
  String annotation,
) {
  return HeimdallPredicate(
    'are annotated with $annotation',
    (item, project) => item.annotations.contains(annotation),
  );
}

HeimdallCondition<HeimdallDeclaration> _classShouldBeAnnotatedWith(
  String annotation,
) {
  return HeimdallCondition('be annotated with $annotation', (item, project) {
    final findings = item.annotations.contains(annotation)
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.name} is not annotated with $annotation',
            ),
          ];

    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallDeclaration> _classShouldNotBeAnnotatedWith(
  String annotation,
) {
  return HeimdallCondition('not be annotated with $annotation', (item, project) {
    final findings = _matchingAnnotations(item, (name) => name == annotation).map(
      (match) {
        final location = item.sourceLocationAt(match.offset);
        return HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: location.line,
          column: location.column,
          message: '${item.name} is annotated with prohibited annotation $annotation',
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
  bool Function(String name) test,
) {
  return item.annotationNodes.where((annotation) => test(annotation.name.name));
}
