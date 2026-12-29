import 'package:heimdall_test/heimdall_test.dart';

/// Matches declarations with a dependency satisfying [targetPredicate].
HeimdallPredicate<HeimdallDeclaration> classDependsOnTarget(
  HeimdallPredicate<HeimdallDeclaration> targetPredicate, {
  String? description,
}) {
  return HeimdallPredicate(
    description ?? 'depend on classes with type name that ${targetPredicate.description}',
    (item, project) => DeclarationDependencyProcessor.declarationDependenciesFrom(
      item,
      project,
    ).any((dependency) => targetPredicate.test(dependency.target, project)),
  );
}

/// Matches declarations without a dependency satisfying [targetPredicate].
HeimdallPredicate<HeimdallDeclaration> classDoesNotDependOnTarget(
  HeimdallPredicate<HeimdallDeclaration> targetPredicate, {
  String? description,
}) {
  return HeimdallPredicate(
    description ?? 'not depend on classes with type name that ${targetPredicate.description}',
    (item, project) => !DeclarationDependencyProcessor.declarationDependenciesFrom(
      item,
      project,
    ).any((dependency) => targetPredicate.test(dependency.target, project)),
  );
}

/// Requires a dependency satisfying [targetPredicate].
HeimdallCondition<HeimdallDeclaration> classShouldDependOnTarget(
  HeimdallPredicate<HeimdallDeclaration> targetPredicate, {
  String? description,
}) {
  return HeimdallCondition(description ?? 'depend on classes with type name that ${targetPredicate.description}', (item, project) {
    final findings =
        DeclarationDependencyProcessor.declarationDependenciesFrom(
          item,
          project,
        ).any((dependency) => targetPredicate.test(dependency.target, project))
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.name} does not depend on a matching class',
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

/// Reports each forbidden dependency at its originating directive's source line.
HeimdallCondition<HeimdallDeclaration> classShouldNotDependOnTarget(
  HeimdallPredicate<HeimdallDeclaration> targetPredicate, {
  String? description,
}) {
  return HeimdallCondition(description ?? 'not depend on classes with type name that ${targetPredicate.description}', (item, project) {
    final findings = DeclarationDependencyProcessor.declarationDependenciesFrom(item, project)
        .where((dependency) => targetPredicate.test(dependency.target, project))
        .map(
          (dependency) => HeimdallValidationInfo(
            filePath: item.sourcePath,
            line: dependency.directive.line,
            message: '${item.name} depends on forbidden ${dependency.target.name}',
          ),
        )
        .toList();
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}
