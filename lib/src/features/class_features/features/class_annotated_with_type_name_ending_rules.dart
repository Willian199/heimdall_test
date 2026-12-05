import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/annotation_extension.dart';

/// Predicate-side DSL for class annotation suffix rules.
extension ClassAnnotatedWithTypeNameEndingPredicateRules on ClassPredicateBuilder {
  /// Selects declarations annotated with a type name ending with [suffix].
  ClassPredicateBuilder areAnnotatedWithTypeNameEndingWith(String suffix) {
    return satisfy(_classAnnotatedWithTypeNameEnding(suffix));
  }

  /// Selects declarations not annotated with a type name ending with [suffix].
  ClassPredicateBuilder areNotAnnotatedWithTypeNameEndingWith(String suffix) {
    return satisfy(
      HeimdallPredicate(
        'are not annotated with type name ending with $suffix',
        (item, project) => !item.annotationNodes.expand((node) => node.typeNames(project, item.node)).any((name) => name.endsWith(suffix)),
      ),
    );
  }

  /// Selects declarations annotated with a type name ending with any suffix in [suffixes].
  ClassPredicateBuilder areAnnotatedWithTypeNameEndingWithAnyOf(
    Iterable<String> suffixes,
  ) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        suffixList.map(_classAnnotatedWithTypeNameEnding),
        description: 'are annotated with type name ending with any of ${suffixList.join(', ')}',
      ),
    );
  }

  /// Selects declarations annotated with type names ending with every suffix in [suffixes].
  ClassPredicateBuilder areAnnotatedWithTypeNameEndingWithAllOf(
    Iterable<String> suffixes,
  ) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.allOf(
        suffixList.map(_classAnnotatedWithTypeNameEnding),
        description: 'are annotated with type names ending with all of ${suffixList.join(', ')}',
      ),
    );
  }

  /// Selects declarations annotated with no name ending with [suffixes].
  ClassPredicateBuilder areAnnotatedWithTypeNameEndingWithNoneOf(
    Iterable<String> suffixes,
  ) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        suffixList.map(_classAnnotatedWithTypeNameEnding),
        description: 'are annotated with type name ending with none of ${suffixList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for class annotation suffix rules.
extension ClassAnnotatedWithTypeNameEndingShouldRules on ClassShouldBuilder {
  /// Requires matching classes to be annotated with a type name ending with [suffix].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithTypeNameEndingWith(String suffix) {
    return satisfy(_classShouldBeAnnotatedWithTypeNameEnding(suffix));
  }

  /// Requires matching classes to not be annotated with a type name ending with [suffix].
  HeimdallRule<HeimdallDeclaration> notBeAnnotatedWithTypeNameEndingWith(String suffix) {
    return satisfy(_classShouldNotBeAnnotatedWithTypeNameEnding(suffix));
  }

  /// Requires matching classes to be annotated with a type name ending with any suffix in [suffixes].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithTypeNameEndingWithAnyOf(
    Iterable<String> suffixes,
  ) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        suffixList.map(_classShouldBeAnnotatedWithTypeNameEnding),
        description: 'be annotated with type name ending with any of ${suffixList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to be annotated with type names ending with every suffix in [suffixes].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithTypeNameEndingWithAllOf(
    Iterable<String> suffixes,
  ) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        suffixList.map(_classShouldBeAnnotatedWithTypeNameEnding),
        description: 'be annotated with type names ending with all of ${suffixList.join(', ')}',
      ),
    );
  }

  /// Requires matching classes to be annotated with no name ending with [suffixes].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithTypeNameEndingWithNoneOf(
    Iterable<String> suffixes,
  ) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        suffixList.map(_classShouldBeAnnotatedWithTypeNameEnding),
        description: 'be annotated with type name ending with none of ${suffixList.join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classAnnotatedWithTypeNameEnding(
  String suffix,
) {
  return HeimdallPredicate(
    'are annotated with type name ending with $suffix',
    (item, project) => item.annotationNodes.expand((node) => node.typeNames(project, item.node)).any((name) => name.endsWith(suffix)),
  );
}

HeimdallCondition<HeimdallDeclaration> _classShouldBeAnnotatedWithTypeNameEnding(String suffix) {
  return HeimdallCondition('be annotated with type name ending with $suffix', (
    item,
    project,
  ) {
    final findings = item.annotationNodes.expand((node) => node.typeNames(project, item.node)).any((name) => name.endsWith(suffix))
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.name} is not annotated with a type name ending with $suffix',
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallDeclaration> _classShouldNotBeAnnotatedWithTypeNameEnding(String suffix) {
  return HeimdallCondition('not be annotated with type name ending with $suffix', (
    item,
    project,
  ) {
    final findings = _matchingAnnotations(item, suffix, project).map(
      (match) {
        final location = item.sourceLocationAt(match.offset);
        return HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: location.line,
          column: location.column,
          message: '${item.name} is annotated with prohibited annotation ending with $suffix',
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
  String suffix,
  HeimdallProject project,
) {
  return item.annotationNodes.where((annotation) => annotation.typeNames(project, item.node).any((name) => name.endsWith(suffix)));
}
