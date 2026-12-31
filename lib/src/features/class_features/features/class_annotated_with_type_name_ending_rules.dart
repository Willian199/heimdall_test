import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/annotation_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for class annotation suffix rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassAnnotatedWithTypeNameEndingPredicateRules on ClassPredicateBuilder {
  /// Selects declarations annotated with a type name ending with [suffix].
  ClassPredicateBuilder areAnnotatedWithTypeNameEndingWith(String suffix, {TypeResolution resolution = TypeResolution.textual, String? fromPackage}) {
    return satisfy(_classAnnotatedWithTypeNameEnding(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects declarations not annotated with a type name ending with [suffix].
  ClassPredicateBuilder areNotAnnotatedWithTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      HeimdallPredicate(
        'are not annotated with type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
        (item, project) => !item.annotationNodes
            .expand((node) => node.typeNames(project, item.node, resolution: resolution, fromPackage: fromPackage))
            .any((name) => name.endsWith(suffix)),
      ),
    );
  }

  /// Selects declarations annotated with a type name ending with any suffix in [suffixes].
  ClassPredicateBuilder areAnnotatedWithTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        suffixList.map((value) => _classAnnotatedWithTypeNameEnding(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are annotated with type name ending with any of ${suffixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects declarations annotated with type names ending with every suffix in [suffixes].
  ClassPredicateBuilder areAnnotatedWithTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.allOf(
        suffixList.map((value) => _classAnnotatedWithTypeNameEnding(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are annotated with type names ending with all of ${suffixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects declarations annotated with no name ending with [suffixes].
  ClassPredicateBuilder areAnnotatedWithTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        suffixList.map((value) => _classAnnotatedWithTypeNameEnding(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are annotated with type name ending with none of ${suffixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

/// Condition-side DSL for class annotation suffix rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassAnnotatedWithTypeNameEndingShouldRules on ClassShouldBuilder {
  /// Requires matching classes to be annotated with a type name ending with [suffix].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_classShouldBeAnnotatedWithTypeNameEnding(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to not be annotated with a type name ending with [suffix].
  HeimdallRule<HeimdallDeclaration> notBeAnnotatedWithTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_classShouldNotBeAnnotatedWithTypeNameEnding(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to be annotated with a type name ending with any suffix in [suffixes].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        suffixList.map((value) => _classShouldBeAnnotatedWithTypeNameEnding(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be annotated with type name ending with any of ${suffixList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires matching classes to be annotated with type names ending with every suffix in [suffixes].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        suffixList.map((value) => _classShouldBeAnnotatedWithTypeNameEnding(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be annotated with type names ending with all of ${suffixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires matching classes to be annotated with no name ending with [suffixes].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        suffixList.map((value) => _classShouldBeAnnotatedWithTypeNameEnding(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be annotated with type name ending with none of ${suffixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classAnnotatedWithTypeNameEnding(
  String suffix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'are annotated with type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.annotationNodes
        .expand((node) => node.typeNames(project, item.node, resolution: resolution, fromPackage: fromPackage))
        .any((name) => name.endsWith(suffix)),
  );
}

HeimdallCondition<HeimdallDeclaration> _classShouldBeAnnotatedWithTypeNameEnding(
  String suffix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallCondition('be annotated with type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution), (
    item,
    project,
  ) {
    final findings =
        item.annotationNodes
            .expand((node) => node.typeNames(project, item.node, resolution: resolution, fromPackage: fromPackage))
            .any((name) => name.endsWith(suffix))
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.name} is not annotated with a type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallDeclaration> _classShouldNotBeAnnotatedWithTypeNameEnding(
  String suffix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallCondition('not be annotated with type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution), (
    item,
    project,
  ) {
    final findings = _matchingAnnotations(item, suffix, project, resolution: resolution, fromPackage: fromPackage).map(
      (match) {
        final location = item.sourceLocationAt(match.offset);
        return HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: location.line,
          column: location.column,
          message: '${item.name} is annotated with prohibited annotation ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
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
  HeimdallProject project, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return item.annotationNodes.where(
    (annotation) => annotation.typeNames(project, item.node, resolution: resolution, fromPackage: fromPackage).any((name) => name.endsWith(suffix)),
  );
}
