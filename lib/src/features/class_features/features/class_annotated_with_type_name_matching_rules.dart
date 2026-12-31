import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/annotation_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for annotation type name regex rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassAnnotatedWithTypeNameMatchingPredicateRules on ClassPredicateBuilder {
  /// Selects declarations annotated with a type name matching [pattern].
  ClassPredicateBuilder areAnnotatedWithTypeNameMatching(RegExp pattern, {TypeResolution resolution = TypeResolution.textual, String? fromPackage}) {
    return satisfy(_classAnnotatedWithTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects declarations not annotated with a type name matching [pattern].
  ClassPredicateBuilder areNotAnnotatedWithTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      HeimdallPredicate(
        'are not annotated with type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
        (item, project) => !item.annotationNodes
            .expand((node) => node.typeNames(project, item.node, resolution: resolution, fromPackage: fromPackage))
            .any(pattern.hasMatch),
      ),
    );
  }

  /// Selects declarations annotated with a type name matching at least one regex in [patterns].
  ClassPredicateBuilder areAnnotatedWithTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        patternList.map((value) => _classAnnotatedWithTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are annotated with type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}'
            .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects declarations annotated with type names matching every regex in [patterns].
  ClassPredicateBuilder areAnnotatedWithTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        patternList.map((value) => _classAnnotatedWithTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are annotated with type names matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}'
            .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects declarations annotated with no name matching [patterns].
  ClassPredicateBuilder areAnnotatedWithTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        patternList.map((value) => _classAnnotatedWithTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are annotated with type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}'
            .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for annotation type name regex rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassAnnotatedWithTypeNameMatchingShouldRules on ClassShouldBuilder {
  /// Requires matching classes to be annotated with a type name matching [pattern].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_classShouldBeAnnotatedWithTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to not be annotated with a type name matching [pattern].
  HeimdallRule<HeimdallDeclaration> notBeAnnotatedWithTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_classShouldNotBeAnnotatedWithTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to be annotated with a type name matching at least one regex in [patterns].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        patternList.map((value) => _classShouldBeAnnotatedWithTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be annotated with type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}'
            .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires matching classes to be annotated with type names matching every regex in [patterns].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        patternList.map((value) => _classShouldBeAnnotatedWithTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be annotated with type names matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}'
            .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires matching classes to be annotated with no name matching [patterns].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        patternList.map((value) => _classShouldBeAnnotatedWithTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be annotated with type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}'
            .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classAnnotatedWithTypeNameMatching(
  RegExp pattern, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'are annotated with type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.annotationNodes
        .expand((node) => node.typeNames(project, item.node, resolution: resolution, fromPackage: fromPackage))
        .any(pattern.hasMatch),
  );
}

HeimdallCondition<HeimdallDeclaration> _classShouldBeAnnotatedWithTypeNameMatching(
  RegExp pattern, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallCondition('be annotated with type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution), (
    item,
    project,
  ) {
    final matchingAnnotation = _matchingAnnotations(item, pattern, project, resolution: resolution, fromPackage: fromPackage).firstOrNull;
    final findings = <HeimdallValidationInfo>[];
    if (matchingAnnotation != null) {
      final location = item.sourceLocationAt(matchingAnnotation.offset);
      findings.add(
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: location.line,
          column: location.column,
          message: '${item.name} is annotated with type name matching ${pattern.displayPattern}'.withPackageOrigin(
            fromPackage,
            resolution: resolution,
          ),
        ),
      );
    } else {
      findings.add(
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: item.line,
          message: '${item.name} is not annotated with a type name matching ${pattern.displayPattern}'.withPackageOrigin(
            fromPackage,
            resolution: resolution,
          ),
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
  RegExp pattern, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallCondition(
    'not be annotated with type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
    (
      item,
      project,
    ) {
      final findings = _matchingAnnotations(item, pattern, project, resolution: resolution, fromPackage: fromPackage).map(
        (match) {
          final location = item.sourceLocationAt(match.offset);
          return HeimdallValidationInfo(
            filePath: item.sourcePath,
            line: location.line,
            column: location.column,
            message: '${item.name} is annotated with prohibited annotation matching ${pattern.displayPattern}'.withPackageOrigin(
              fromPackage,
              resolution: resolution,
            ),
          );
        },
      ).toList();
      return HeimdallFindings(
        subject: item,
        passed: findings.isEmpty,
        findings: findings,
      );
    },
  );
}

Iterable<Annotation> _matchingAnnotations(
  HeimdallDeclaration item,
  RegExp pattern,
  HeimdallProject project, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return item.annotationNodes.where(
    (annotation) => annotation.typeNames(project, item.node, resolution: resolution, fromPackage: fromPackage).any(pattern.hasMatch),
  );
}
