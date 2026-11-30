import 'package:heimdall_test/src/library/layers/heimdall_layers.dart';
import 'package:heimdall_test/src/library/layers/layer_configuration.dart';
import 'package:heimdall_test/src/library/layers/layer_constraint.dart';
import 'package:meta/meta.dart';

/// Fluent step used to declare layer access constraints.
final class HeimdallLayerGate {
  /// Creates an access step sharing its originating builder's configuration.
  @internal
  HeimdallLayerGate.internal(this._builder, this._configuration, this._name);

  final HeimdallLayers _builder;
  final LayerConfiguration _configuration;
  final String _name;

  /// Allows this layer to access only [layerNames].
  HeimdallLayers mayOnlyAccessLayers(List<String> layerNames) {
    _configuration.constraints.add(LayerConstraint.onlyAccess(_name, layerNames));
    return _builder;
  }

  /// Prevents this layer from accessing any other declared layer.
  HeimdallLayers mayNotAccessAnyLayer() {
    _configuration.constraints.add(LayerConstraint.onlyAccess(_name, const []));
    return _builder;
  }

  /// Allows this layer to be accessed only by [layerNames].
  HeimdallLayers mayOnlyBeAccessedByLayers(List<String> layerNames) {
    _configuration.constraints.add(LayerConstraint.onlyBeAccessedBy(_name, layerNames));
    return _builder;
  }

  /// Prevents any declared layer from accessing this layer.
  HeimdallLayers mayNotBeAccessedByAnyLayer() {
    _configuration.constraints.add(LayerConstraint.onlyBeAccessedBy(_name, const []));
    return _builder;
  }
}
