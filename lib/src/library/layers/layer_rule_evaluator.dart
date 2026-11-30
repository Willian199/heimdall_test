import 'package:heimdall_test/src/core.dart';
import 'package:heimdall_test/src/library/layers/layer_configuration.dart';
import 'package:heimdall_test/src/util/analysis/declaration_dependency_queries.dart';
import 'package:meta/meta.dart';

/// Evaluates declaration dependencies against a layer builder's configuration.
@internal
final class LayerRuleEvaluator {
  /// Retains the shared configuration so builder changes remain visible.
  const LayerRuleEvaluator(this._configuration);

  final LayerConfiguration _configuration;

  /// Selects declarations assigned to a declared layer.
  Iterable<HeimdallDeclaration> selectDeclarations(HeimdallProject project) =>
      project.declarations.where((declaration) => _configuration.layerOf(declaration.relativePath) != null);

  /// Reports forbidden crossings at the directive introducing the dependency.
  HeimdallFindings<HeimdallDeclaration> checkDeclaration(
    HeimdallDeclaration item,
    HeimdallProject project,
  ) {
    final sourceLayer = _configuration.layerOf(item.relativePath);
    if (sourceLayer == null) {
      return HeimdallFindings(subject: item, passed: true);
    }

    final findings = <HeimdallValidationInfo>[];
    // One finding per declaration, directive, URI branch and destination layer.
    final seen = <(Directive, String, String?)>{};
    for (final dependency in allDeclarationDependenciesFrom(item, project)) {
      final targetLayer = _configuration.layerOf(dependency.target.relativePath);
      if (!seen.add((dependency.directive, dependency.targetUri, targetLayer))) {
        continue;
      }
      if (!_configuration.forbidsAccess(sourceLayer, targetLayer)) {
        continue;
      }

      final access = targetLayer == null ? 'accesses undeclared layer' : 'may not access $targetLayer';
      findings.add(
        HeimdallValidationInfo(
          filePath: project.dependencyOf(dependency.directive).originPath,
          line: dependency.directive.line,
          message: '${item.name} in layer $sourceLayer $access via ${dependency.targetUri}',
        ),
      );
    }
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  }
}
