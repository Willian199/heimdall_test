import 'package:heimdall_test/src/core.dart';
import 'package:heimdall_test/src/library/layers/layer_configuration.dart';
import 'package:heimdall_test/src/library/layers/layer_export_path.dart';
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

  /// Classifies imported files once for this evaluation, then checks their uses.
  /// The temporary assignments are discarded before the next rule check.
  Iterable<HeimdallValidationInfo> checkDeclarations(HeimdallProject project) sync* {
    final layers = {for (final file in project.files) file: _configuration.layerOf(file.relativePath)};
    final distinctLayers = layers.values.toSet();

    for (final file in project.files) {
      final sourceLayer = layers[file];

      if (sourceLayer == null) {
        continue;
      }

      final forbiddenLayers = <String?>{
        for (final targetLayer in distinctLayers)
          if (_configuration.forbidsAccess(sourceLayer, targetLayer)) targetLayer,
      };

      if (forbiddenLayers.isEmpty) {
        continue;
      }

      for (final declaration in file.members) {
        yield* _checkDeclaration(declaration, project, layers, sourceLayer, forbiddenLayers);
      }
    }
  }

  /// Finds direct and reexported paths per import, without reading missing files.
  Iterable<LayerPathDependency> pathDependencies(HeimdallProject project) sync* {
    if (_configuration.dependencyScope == LayerDependencyScope.importedFiles ||
        _configuration.dependencyScope == LayerDependencyScope.declaredLayers &&
            !_configuration.layers.values.any((layer) => layer.usesDependencyPaths)) {
      return;
    }
    final root = p.normalize(project.rootPath);
    // Traverse imported export paths without retaining completed lookup results.
    final exportPaths = LayerExportPathIndex(project);
    for (final file in project.files) {
      final sourceLayer = _configuration.layerOf(file.relativePath);
      if (sourceLayer == null) {
        continue;
      }
      const resolver = DependencyProcessor();
      for (final directive in file.importDirectives) {
        final seen = <(String, String, String?)>{};
        for (final uri in directive.targetUris) {
          final path = resolver.resolveLocalUri(file, uri);
          if (path == null || !p.isWithin(root, path)) {
            continue;
          }
          final target = project.unitAtPath(path);
          if (target != null) {
            for (final exported in exportPaths.throughImport(target, directive, uri)) {
              final relativePath = PathMatcher.normalizePath(p.relative(exported.targetPath, from: root));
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
          final relativePath = PathMatcher.normalizePath(p.relative(path, from: root));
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
  Iterable<HeimdallValidationInfo> _checkDeclaration(
    HeimdallDeclaration item,
    HeimdallProject project,
    Map<HeimdallSourceFile, String?> layers,
    String sourceLayer,
    Set<String?> forbiddenLayers,
  ) sync* {
    // One finding per declaration, directive, URI branch and destination layer.
    final seen = <(Directive, String, String?)>{};
    final dependencies = DeclarationDependencyProcessor.allDeclarationDependenciesFrom(
      item,
      project,
      whereTarget: (target) => forbiddenLayers.contains(layers[target.unit]),
    );

    for (final dependency in dependencies) {
      final targetLayer = layers[dependency.target.unit];

      if (!seen.add((dependency.directive, dependency.targetUri, targetLayer))) {
        continue;
      }

      final access = targetLayer == null ? 'accesses undeclared layer' : 'may not access $targetLayer';
      final source = project.referenceSources.sourceOf(dependency.directive);

      if (source == null) {
        throw StateError('Dependency directive does not belong to this project.');
      }

      yield HeimdallValidationInfo(
        filePath: source.absolutePath,
        line: dependency.directive.line,
        message: '${item.name} in layer $sourceLayer $access via ${dependency.targetUri}',
      );
    }
  }
}
