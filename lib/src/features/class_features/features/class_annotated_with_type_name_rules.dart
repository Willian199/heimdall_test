import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/annotation_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for exact class annotation rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassAnnotatedWithPredicateRules on ClassPredicateBuilder {
  /// Selects declarations annotated with [annotation].
  ClassPredicateBuilder areAnnotatedWith(String annotation, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(_classAnnotatedWith(annotation, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects declarations not annotated with [annotation].
  ClassPredicateBuilder areNotAnnotatedWith(String annotation, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(
      HeimdallPredicate(
        'are not annotated with $annotation'.withPackageOrigin(fromPackage, resolution: resolution),
        (item, project) => !item.annotationNodes.any(
          (node) => node.hasTypeName(
            annotation,
            project: project,
            source: item.node,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        ),
      ),
    );
  }

  /// Selects declarations annotated with at least one annotation in [annotations].
  ClassPredicateBuilder areAnnotatedWithAnyOf(
    Iterable<String> annotations, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final annotationList = annotations.toNonEmptyList('annotations');
    return satisfy(
      HeimdallPredicate.anyOf(
        annotationList.map(
          (value) => _classAnnotatedWith(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'are annotated with any of ${annotationList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects declarations annotated with every annotation in [annotations].
  ClassPredicateBuilder areAnnotatedWithAllOf(
    Iterable<String> annotations, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final annotationList = annotations.toNonEmptyList('annotations');
    return satisfy(
      HeimdallPredicate.allOf(
        annotationList.map(
          (value) => _classAnnotatedWith(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'are annotated with all of ${annotationList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects declarations annotated with none of [annotations].
  ClassPredicateBuilder areAnnotatedWithNoneOf(
    Iterable<String> annotations, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final annotationList = annotations.toNonEmptyList('annotations');
    return satisfy(
      HeimdallPredicate.noneOf(
        annotationList.map(
          (value) => _classAnnotatedWith(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'are annotated with none of ${annotationList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for exact class annotation rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassAnnotatedWithShouldRules on ClassShouldBuilder {
  /// Requires matching classes to be annotated with [annotation].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWith(
    String annotation, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(_classShouldBeAnnotatedWith(annotation, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to not be annotated with [annotation].
  HeimdallRule<HeimdallDeclaration> notBeAnnotatedWith(
    String annotation, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(
      _classShouldNotBeAnnotatedWith(annotation, resolution: resolution, fromPackage: fromPackage),
    );
  }

  /// Requires matching classes to be annotated with at least one annotation in [annotations].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithAnyOf(
    Iterable<String> annotations, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final annotationList = annotations.toNonEmptyList('annotations');
    return satisfy(
      HeimdallCondition.anyOf(
        annotationList.map(
          (value) => _classShouldBeAnnotatedWith(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'be annotated with any of ${annotationList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires matching classes to be annotated with every annotation in [annotations].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithAllOf(
    Iterable<String> annotations, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final annotationList = annotations.toNonEmptyList('annotations');
    return satisfy(
      HeimdallCondition.allOf(
        annotationList.map(
          (value) => _classShouldBeAnnotatedWith(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'be annotated with all of ${annotationList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires matching classes to be annotated with none of [annotations].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithNoneOf(
    Iterable<String> annotations, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final annotationList = annotations.toNonEmptyList('annotations');
    return satisfy(
      HeimdallCondition.noneOf(
        annotationList.map(
          (value) => _classShouldBeAnnotatedWith(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'be annotated with none of ${annotationList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classAnnotatedWith(
  String annotation, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'are annotated with $annotation'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.annotationNodes.any(
      (node) => node.hasTypeName(
        annotation,
        project: project,
        source: item.node,
        resolution: resolution,
        fromPackage: fromPackage,
      ),
    ),
  );
}

HeimdallCondition<HeimdallDeclaration> _classShouldBeAnnotatedWith(
  String annotation, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return HeimdallCondition('be annotated with $annotation'.withPackageOrigin(fromPackage, resolution: resolution), (item, project) {
    final findings =
        item.annotationNodes.any(
          (node) => node.hasTypeName(
            annotation,
            project: project,
            source: item.node,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        )
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.name} is not annotated with $annotation'.withPackageOrigin(fromPackage, resolution: resolution),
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
  String annotation, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return HeimdallCondition('not be annotated with $annotation'.withPackageOrigin(fromPackage, resolution: resolution), (item, project) {
    final findings = item.annotationNodes
        .where(
          (node) => node.hasTypeName(
            annotation,
            project: project,
            source: item.node,
            resolution: resolution,
            fromPackage: fromPackage,
          ),
        )
        .map(
          (match) {
            final location = item.sourceLocationAt(match.offset);
            return HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: location.line,
              column: location.column,
              message: '${item.name} is annotated with prohibited annotation $annotation'.withPackageOrigin(fromPackage, resolution: resolution),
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
