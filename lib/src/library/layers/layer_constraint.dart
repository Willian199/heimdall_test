import 'package:heimdall_test/src/util/enum/layer_constraint_direction.dart';
import 'package:heimdall_test/src/util/enum/layer_constraint_mode.dart';
import 'package:meta/meta.dart';

/// An outgoing or incoming access restriction for one named layer.
@internal
final class LayerConstraint {
  /// Restricts which layers [layer] can access.
  const LayerConstraint.onlyAccess(this.layer, this.layers) : direction = LayerConstraintDirection.access, mode = LayerConstraintMode.allowOnly;

  /// Restricts which layers can access [layer].
  const LayerConstraint.onlyBeAccessedBy(this.layer, this.layers)
    : direction = LayerConstraintDirection.beAccessedBy,
      mode = LayerConstraintMode.allowOnly;

  /// Prevents [layer] from accessing [layers], without restricting other layers.
  const LayerConstraint.denyAccess(this.layer, this.layers) : direction = LayerConstraintDirection.access, mode = LayerConstraintMode.deny;

  /// Prevents [layers] from accessing [layer], without restricting other layers.
  const LayerConstraint.denyBeAccessedBy(this.layer, this.layers)
    : direction = LayerConstraintDirection.beAccessedBy,
      mode = LayerConstraintMode.deny;

  /// Layer on which this restriction was declared.
  final String layer;

  /// Layers permitted or forbidden by [mode], in the configured [direction].
  final List<String> layers;

  /// Whether this restriction applies to outgoing or incoming access.
  final LayerConstraintDirection direction;

  /// Whether [layers] lists the only permitted layers or the forbidden layers.
  final LayerConstraintMode mode;

  /// Whether the directed access violates this constraint.
  bool forbidsAccess(String sourceLayer, String targetLayer) => switch (direction) {
    LayerConstraintDirection.access => layer == sourceLayer && _forbidsLayer(targetLayer),
    LayerConstraintDirection.beAccessedBy => layer == targetLayer && _forbidsLayer(sourceLayer),
  };

  bool _forbidsLayer(String name) => switch (mode) {
    LayerConstraintMode.allowOnly => !layers.contains(name),
    LayerConstraintMode.deny => layers.contains(name),
  };
}
