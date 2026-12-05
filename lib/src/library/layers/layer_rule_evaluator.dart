import 'package:heimdall_test/src/core.dart';
import 'package:heimdall_test/src/library/layers/layer_configuration.dart';
import 'package:heimdall_test/src/library/layers/layer_export_path.dart';
import 'package:heimdall_test/src/util/analysis/declaration_dependency_queries.dart';
import 'package:heimdall_test/src/util/enum/layer_dependency_scope.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;

/// A local import or barrel route to a non-imported target inside the root.
@internal
typedef LayerPathDependency = ({
  HeimdallSourceFile file,
  ImportDirective directive,
  String targetUri,
  String sourceLayer,
  String? targetLayer,
});

/// Evaluates declaration dependencies against a layer builder's configuration.
@internal
final class LayerRuleEvaluator {
  /// Retains the shared configuration so builder changes remain visible.
  const LayerRuleEvaluator(this._configuration);

  final LayerConfiguration _configuration;

  /// Selects declarations assigned to a declared layer.
  Iterable<HeimdallDeclaration> selectDeclarations(HeimdallProject project) =>
      project.declarations.where((declaration) => _configuration.layerOf(declaration.relativePath) != null);

  /// Finds direct and reexported paths per import, without reading missing files.
  Iterable<LayerPathDependency> pathDependencies(HeimdallProject project) sync* {
    if (_configuration.dependencyScope == LayerDependencyScope.importedFiles ||
        _configuration.dependencyScope == LayerDependencyScope.declaredLayers &&
            !_configuration.layers.values.any((layer) => layer.usesDependencyPaths)) {
      return;
    }
    final root = p.normalize(project.rootPath);
    // Keep Layer caches check-local, including when builders use the same project.
    final exportPaths = LayerExportPathIndex(project);
    for (final file in project.files) {
      final sourceLayer = _configuration.layerOf(file.relativePath);
      if (sourceLayer == null) {
        continue;
      }
      final resolver = DependencyResolver(project.filesByPath, project.packageOf(file));
      for (final directive in file.importDirectives) {
        final seen = <(String, String, String?)>{};
        for (final uri in directive.targetUris) {
          final path = resolver.resolveLocalUri(file, uri);
          if (path == null || !p.isWithin(root, path)) {
            continue;
          }
          final target = project.filesByPath[path];
          if (target != null) {
            for (final exported in exportPaths.throughImport(target, directive, uri)) {
              final relativePath = normalizePath(p.relative(exported.targetPath, from: root));
              final targetLayer = _configuration.layerOf(relativePath, dependencyPaths: true);
              if (seen.add((uri, exported.targetPath, targetLayer))) {
                yield (
                  file: file,
                  directive: directive,
                  targetUri: exported.targetUris.join(' -> '),
                  sourceLayer: sourceLayer,
                  targetLayer: targetLayer,
                );
              }
            }
            continue;
          }
          final relativePath = normalizePath(p.relative(path, from: root));
          final targetLayer = _configuration.layerOf(relativePath, dependencyPaths: true);
          if (seen.add((uri, path, targetLayer))) {
            yield (file: file, directive: directive, targetUri: uri, sourceLayer: sourceLayer, targetLayer: targetLayer);
          }
        }
      }
    }
  }

  /// Uses the same access constraints for import-path evidence.
  Iterable<HeimdallValidationInfo> checkPathDependencies(Iterable<LayerPathDependency> dependencies) sync* {
    for (final dependency in dependencies) {
      if (!_configuration.forbidsAccess(dependency.sourceLayer, dependency.targetLayer)) {
        continue;
      }
      final access = dependency.targetLayer == null ? 'accesses undeclared layer' : 'may not access ${dependency.targetLayer}';
      yield HeimdallValidationInfo(
        filePath: dependency.file.absolutePath,
        line: dependency.directive.line,
        message: 'Layer ${dependency.sourceLayer} $access via ${dependency.targetUri} (import path fallback)',
      );
    }
  }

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
