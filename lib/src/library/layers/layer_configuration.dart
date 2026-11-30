import 'package:heimdall_test/src/library/layers/layer_constraint.dart';
import 'package:heimdall_test/src/mapper/importer/path_matcher.dart';
import 'package:meta/meta.dart';

/// Mutable configuration shared by one layer builder and its rules.
@internal
final class LayerConfiguration {
  /// Path patterns in layer definition order; the first matching layer wins.
  final Map<String, List<String>> pathsByLayer = {};

  /// Cumulative restrictions; access must satisfy every applicable constraint.
  final List<LayerConstraint> constraints = [];

  /// Whether dependencies on undeclared target layers should be ignored.
  bool onlyDependenciesInLayers = false;

  /// Finds the first layer whose patterns match [relativePath].
  String? layerOf(String relativePath) {
    for (final entry in pathsByLayer.entries) {
      if (entry.value.any((pattern) => pathMatches(relativePath, pattern))) {
        return entry.key;
      }
    }
    return null;
  }

  /// Applies dependency scope and both outgoing and incoming restrictions.
  bool forbidsAccess(String sourceLayer, String? targetLayer) {
    if (targetLayer == null) {
      return !onlyDependenciesInLayers;
    }
    return constraints.any((constraint) => constraint.forbidsAccess(sourceLayer, targetLayer));
  }
}
