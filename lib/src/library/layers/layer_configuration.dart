import 'package:heimdall_test/src/library/layers/heimdall_layer_definition.dart';
import 'package:heimdall_test/src/library/layers/layer_constraint.dart';
import 'package:heimdall_test/src/util/enum/layer_constraint_direction.dart';
import 'package:heimdall_test/src/util/enum/layer_dependency_scope.dart';
import 'package:heimdall_test/src/util/path_matcher.dart';
import 'package:meta/meta.dart';

/// Mutable configuration shared by one layer builder and its rules.
@internal
final class LayerConfiguration {
  /// Layers in definition order; the first matching layer wins.
  final Map<String, HeimdallLayerDefinition> layers = {};

  /// Cumulative restrictions; access must satisfy every applicable constraint.
  final List<LayerConstraint> constraints = [];

  /// Which targets are available to the layer rule.
  LayerDependencyScope dependencyScope = LayerDependencyScope.importedFiles;

  /// Finds the first layer whose patterns match [relativePath].
  String? layerOf(String relativePath, {bool dependencyPaths = false}) {
    for (final entry in layers.entries) {
      if (entry.value.usesDependencyPaths != dependencyPaths) {
        continue;
      }
      if (entry.value.pathPatterns.any((pattern) => PathMatcher.pathMatches(relativePath, pattern))) {
        return entry.key;
      }
    }
    return null;
  }

  /// Applies dependency scope and both outgoing and incoming restrictions.
  bool forbidsAccess(String sourceLayer, String? targetLayer) {
    if (targetLayer == null) {
      return dependencyScope != LayerDependencyScope.declaredLayers;
    }
    return constraints.any((constraint) => constraint.forbidsAccess(sourceLayer, targetLayer));
  }

  /// Rejects scopes and source roles that cannot evaluate fallback layers.
  void validate() {
    final dependencyLayers = {
      for (final entry in layers.entries)
        if (entry.value.usesDependencyPaths) entry.key,
    };
    if (dependencyLayers.isEmpty) {
      return;
    }
    if (dependencyScope == LayerDependencyScope.importedFiles) {
      throw StateError('definedByDependencyPaths requires consideringAllDependencies() or consideringOnlyDependenciesInLayers().');
    }
    for (final constraint in constraints) {
      final sources = constraint.direction == LayerConstraintDirection.access ? [constraint.layer] : constraint.layers;
      for (final source in sources) {
        if (dependencyLayers.contains(source)) {
          throw StateError(
            'Dependency layer "$source" cannot be used as a dependency source: '
            'its files are not loaded. Use it as a target of dependency restrictions.',
          );
        }
      }
    }
  }
}
