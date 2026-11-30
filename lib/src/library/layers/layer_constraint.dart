import 'package:heimdall_test/src/util/enum/layer_constraint_direction.dart';
import 'package:meta/meta.dart';

/// An outgoing or incoming access restriction for one named layer.
@internal
final class LayerConstraint {
  /// Restricts which layers [layer] can access.
  const LayerConstraint.onlyAccess(this.layer, this.layers) : direction = LayerConstraintDirection.access;

  /// Restricts which layers can access [layer].
  const LayerConstraint.onlyBeAccessedBy(this.layer, this.layers) : direction = LayerConstraintDirection.beAccessedBy;

  /// Layer on which this restriction was declared.
  final String layer;

  /// Layers permitted by this restriction, in the configured direction.
  final List<String> layers;

  /// Whether this restriction applies to outgoing or incoming access.
  final LayerConstraintDirection direction;

  /// Whether the directed access violates this constraint.
  bool forbidsAccess(String sourceLayer, String targetLayer) => switch (direction) {
    LayerConstraintDirection.access => layer == sourceLayer && !layers.contains(targetLayer),
    LayerConstraintDirection.beAccessedBy => layer == targetLayer && !layers.contains(sourceLayer),
  };
}
