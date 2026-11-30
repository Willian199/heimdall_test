import 'package:heimdall_test/src/library/layers/heimdall_layers.dart';
import 'package:heimdall_test/src/library/layers/layer_configuration.dart';
import 'package:meta/meta.dart';

/// Fluent step used to assign path patterns to a layer.
final class HeimdallLayerDefinition {
  /// Creates a definition step sharing its originating builder's configuration.
  @internal
  HeimdallLayerDefinition.internal(this._builder, this._configuration, this._name);

  final HeimdallLayers _builder;
  final LayerConfiguration _configuration;
  final String _name;

  /// Defines the layer by source path patterns.
  ///
  /// Redefining a layer replaces its patterns without changing matching order.
  HeimdallLayers definedBy(List<String> pathPatterns) {
    _configuration.pathsByLayer[_name] = pathPatterns;
    return _builder;
  }
}
