import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/annotation_extension.dart';

/// Predicate-side DSL for exact class annotation rules.
extension ClassAnnotatedWithPredicateRules on ClassPredicateBuilder {
  /// Selects declarations annotated with [annotation].
  ClassPredicateBuilder areAnnotatedWith(String annotation, {bool strictNullability = false}) {
    return satisfy(_classAnnotatedWith(annotation, strictNullability: strictNullability));
  }

  /// Selects declarations not annotated with [annotation].
  ClassPredicateBuilder areNotAnnotatedWith(String annotation, {bool strictNullability = false}) {
    return satisfy(
      HeimdallPredicate(
        'are not annotated with $annotation',
        (item, project) => !item.annotationNodes.any(
          (node) => node.hasTypeName(annotation, strictNullability: strictNullability, project: project, source: item.node),
        ),
      ),
    );
  }

  /// Selects declarations annotated with at least one annotation in [annotations].
  ClassPredicateBuilder areAnnotatedWithAnyOf(Iterable<String> annotations, {bool strictNullability = false}) {
    final annotationList = annotations.toNonEmptyList('annotations');
    return satisfy(
      HeimdallPredicate.anyOf(
        annotationList.map((value) => _classAnnotatedWith(value, strictNullability: strictNullability)),
        description: 'are annotated with any of ${annotationList.join(', ')}',
      ),
    );
  }

  /// Selects declarations annotated with every annotation in [annotations].
  ClassPredicateBuilder areAnnotatedWithAllOf(Iterable<String> annotations, {bool strictNullability = false}) {
    final annotationList = annotations.toNonEmptyList('annotations');
    return satisfy(
      HeimdallPredicate.allOf(
        annotationList.map((value) => _classAnnotatedWith(value, strictNullability: strictNullability)),
        description: 'are annotated with all of ${annotationList.join(', ')}',
      ),
    );
  }

  /// Selects declarations annotated with none of [annotations].
  ClassPredicateBuilder areAnnotatedWithNoneOf(Iterable<String> annotations, {bool strictNullability = false}) {
    final annotationList = annotations.toNonEmptyList('annotations');
    return satisfy(
      HeimdallPredicate.noneOf(
        annotationList.map((value) => _classAnnotatedWith(value, strictNullability: strictNullability)),
        description: 'are annotated with none of ${annotationList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for exact class annotation rules.
extension ClassAnnotatedWithShouldRules on ClassShouldBuilder {
  /// Requires matching classes to be annotated with [annotation].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWith(String annotation, {bool strictNullability = false}) {
    return satisfy(_classShouldBeAnnotatedWith(annotation, strictNullability: strictNullability));
  }

  /// Requires matching classes to not be annotated with [annotation].
  HeimdallRule<HeimdallDeclaration> notBeAnnotatedWith(String annotation, {bool strictNullability = false}) {
    return satisfy(_classShouldNotBeAnnotatedWith(annotation, strictNullability: strictNullability));
  }

  /// Requires matching classes to be annotated with at least one annotation in [annotations].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithAnyOf(Iterable<String> annotations, {bool strictNullability = false}) {
    final annotationList = annotations.toNonEmptyList('annotations');
    return satisfy(
      HeimdallCondition.anyOf(
        annotationList.map((value) => _classShouldBeAnnotatedWith(value, strictNullability: strictNullability)),
        description: 'be annotated with any of ${annotationList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to be annotated with every annotation in [annotations].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithAllOf(Iterable<String> annotations, {bool strictNullability = false}) {
    final annotationList = annotations.toNonEmptyList('annotations');
    return satisfy(
      HeimdallCondition.allOf(
        annotationList.map((value) => _classShouldBeAnnotatedWith(value, strictNullability: strictNullability)),
        description: 'be annotated with all of ${annotationList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to be annotated with none of [annotations].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithNoneOf(Iterable<String> annotations, {bool strictNullability = false}) {
    final annotationList = annotations.toNonEmptyList('annotations');
    return satisfy(
      HeimdallCondition.noneOf(
        annotationList.map((value) => _classShouldBeAnnotatedWith(value, strictNullability: strictNullability)),
        description: 'be annotated with none of ${annotationList.join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classAnnotatedWith(String annotation, {bool strictNullability = false}) {
  return HeimdallPredicate(
    'are annotated with $annotation',
    (item, project) =>
        item.annotationNodes.any((node) => node.hasTypeName(annotation, strictNullability: strictNullability, project: project, source: item.node)),
  );
}

HeimdallCondition<HeimdallDeclaration> _classShouldBeAnnotatedWith(String annotation, {bool strictNullability = false}) {
  return HeimdallCondition('be annotated with $annotation', (item, project) {
    final findings =
        item.annotationNodes.any((node) => node.hasTypeName(annotation, strictNullability: strictNullability, project: project, source: item.node))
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

HeimdallCondition<HeimdallDeclaration> _classShouldNotBeAnnotatedWith(String annotation, {bool strictNullability = false}) {
  return HeimdallCondition('not be annotated with $annotation', (item, project) {
    final findings = item.annotationNodes
        .where((node) => node.hasTypeName(annotation, strictNullability: strictNullability, project: project, source: item.node))
        .map(
          (match) {
            final location = item.sourceLocationAt(match.offset);
            return HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: location.line,
              column: location.column,
              message: '${item.name} is annotated with prohibited annotation $annotation',
            );
          },
        )
        .toList();

    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}
