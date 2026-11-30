import 'package:heimdall_test/src/core.dart';
import 'package:heimdall_test/src/library/layers/heimdall_layer_definition.dart';
import 'package:heimdall_test/src/library/layers/heimdall_layer_gate.dart';
import 'package:heimdall_test/src/library/layers/layer_configuration.dart';
import 'package:heimdall_test/src/library/layers/layer_rule_evaluator.dart';

/// Creates a layer architecture builder.
HeimdallLayers heimdallLayers() => HeimdallLayers();

/// Builder for layer-based architecture rules.
///
/// Define layers by path patterns, add access constraints, and call [asRule] to
/// produce an executable Heimdall rule.
final class HeimdallLayers {
  final _configuration = LayerConfiguration();

  /// Starts defining a layer named [name].
  ///
  /// When path patterns overlap, the first declared matching layer wins.
  HeimdallLayerDefinition layer(String name) => HeimdallLayerDefinition.internal(this, _configuration, name);

  /// Ignores dependencies whose target is not assigned to any declared layer.
  HeimdallLayers consideringOnlyDependenciesInLayers() {
    _configuration.onlyDependenciesInLayers = true;
    return this;
  }

  /// Reports dependencies whose target is outside all declared layers.
  HeimdallLayers consideringAllDependencies() {
    _configuration.onlyDependenciesInLayers = false;
    return this;
  }

  /// Starts defining access rules for layer [name].
  HeimdallLayerGate whereLayer(String name) => HeimdallLayerGate.internal(this, _configuration, name);

  /// Builds the layer architecture rule.
  ///
  /// Rules share this builder's configuration. Later layer definitions, access
  /// constraints and dependency-scope changes remain visible when checking them.
  HeimdallRule<HeimdallDeclaration> asRule() {
    final evaluator = LayerRuleEvaluator(_configuration);
    return HeimdallRule(
      descriptionPrefix: 'Heimdall layer sight',
      selector: evaluator.selectDeclarations,
      predicate: const HeimdallPredicate(
        'declarations in declared layers',
        _alwaysLayerCandidate,
      ),
      condition: HeimdallCondition('satisfy layer constraints', evaluator.checkDeclaration),
    );
  }
}

bool _alwaysLayerCandidate(HeimdallDeclaration item, HeimdallProject _) => true;
