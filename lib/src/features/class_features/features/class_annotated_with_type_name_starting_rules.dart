import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/annotation_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for class annotation prefix rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassAnnotatedWithTypeNameStartingPredicateRules on ClassPredicateBuilder {
  /// Selects declarations annotated with a type name starting with [prefix].
  ClassPredicateBuilder areAnnotatedWithTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_classAnnotatedWithTypeNameStarting(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects declarations not annotated with a type name starting with [prefix].
  ClassPredicateBuilder areNotAnnotatedWithTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      HeimdallPredicate(
        'are not annotated with type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
        (item, project) => !item.annotationNodes
            .expand((node) => node.typeNames(project, item.node, resolution: resolution, fromPackage: fromPackage))
            .any((name) => name.startsWith(prefix)),
      ),
    );
  }

  /// Selects declarations annotated with a type name starting with any prefix in [prefixes].
  ClassPredicateBuilder areAnnotatedWithTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        prefixList.map((value) => _classAnnotatedWithTypeNameStarting(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are annotated with type name starting with any of ${prefixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects declarations annotated with type names starting with every prefix in [prefixes].
  ClassPredicateBuilder areAnnotatedWithTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.allOf(
        prefixList.map((value) => _classAnnotatedWithTypeNameStarting(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are annotated with type names starting with all of ${prefixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects declarations annotated with no name starting with [prefixes].
  ClassPredicateBuilder areAnnotatedWithTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        prefixList.map((value) => _classAnnotatedWithTypeNameStarting(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'are annotated with type name starting with none of ${prefixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

/// Condition-side DSL for class annotation prefix rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassAnnotatedWithTypeNameStartingShouldRules on ClassShouldBuilder {
  /// Requires matching classes to be annotated with a type name starting with [prefix].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_classShouldBeAnnotatedWithTypeNameStarting(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to not be annotated with a type name starting with [prefix].
  HeimdallRule<HeimdallDeclaration> notBeAnnotatedWithTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_classShouldNotBeAnnotatedWithTypeNameStarting(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching classes to be annotated with a type name starting with any prefix in [prefixes].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.anyOf(
        prefixList.map((value) => _classShouldBeAnnotatedWithTypeNameStarting(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be annotated with type name starting with any of ${prefixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires matching classes to be annotated with type names starting with every prefix in [prefixes].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.allOf(
        prefixList.map((value) => _classShouldBeAnnotatedWithTypeNameStarting(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be annotated with type names starting with all of ${prefixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires matching classes to be annotated with no name starting with [prefixes].
  HeimdallRule<HeimdallDeclaration> beAnnotatedWithTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.noneOf(
        prefixList.map((value) => _classShouldBeAnnotatedWithTypeNameStarting(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'be annotated with type name starting with none of ${prefixList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classAnnotatedWithTypeNameStarting(
  String prefix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'are annotated with type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.annotationNodes
        .expand((node) => node.typeNames(project, item.node, resolution: resolution, fromPackage: fromPackage))
        .any((name) => name.startsWith(prefix)),
  );
}

HeimdallCondition<HeimdallDeclaration> _classShouldBeAnnotatedWithTypeNameStarting(
  String prefix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallCondition('be annotated with type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution), (
    item,
    project,
  ) {
    final findings =
        item.annotationNodes
            .expand((node) => node.typeNames(project, item.node, resolution: resolution, fromPackage: fromPackage))
            .any((name) => name.startsWith(prefix))
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.name} is not annotated with a type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallDeclaration> _classShouldNotBeAnnotatedWithTypeNameStarting(
  String prefix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallCondition('not be annotated with type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution), (
    item,
    project,
  ) {
    final findings = _matchingAnnotations(item, prefix, project, resolution: resolution, fromPackage: fromPackage).map(
      (match) {
        final location = item.sourceLocationAt(match.offset);
        return HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: location.line,
          column: location.column,
          message: '${item.name} is annotated with prohibited annotation starting with $prefix'.withPackageOrigin(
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
  });
}

Iterable<Annotation> _matchingAnnotations(
  HeimdallDeclaration item,
  String prefix,
  HeimdallProject project, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return item.annotationNodes.where(
    (annotation) => annotation.typeNames(project, item.node, resolution: resolution, fromPackage: fromPackage).any((name) => name.startsWith(prefix)),
  );
}
