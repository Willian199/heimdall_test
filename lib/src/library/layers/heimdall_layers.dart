import 'package:heimdall_test/src/core.dart';
import 'package:heimdall_test/src/library/layers/heimdall_layer_definition.dart';
import 'package:heimdall_test/src/library/layers/heimdall_layer_gate.dart';
import 'package:heimdall_test/src/library/layers/layer_configuration.dart';
import 'package:heimdall_test/src/library/layers/layer_rule_evaluator.dart';

/// Creates a layer architecture builder.
HeimdallLayers heimdallLayers() => HeimdallLayers();

/// Builder for layer-based architecture rules.
///
/// Define layers with [layer], add dependency restrictions with [whereLayer],
/// and call [asRule] to produce an executable rule.
///
/// If `UserService` in `Application` uses an imported `User` in `Domain`, the
/// dependency is `Application -> Domain`. It must satisfy the outgoing
/// restrictions on `Application` and the incoming restrictions on `Domain`.
/// Dependencies between declared layers are allowed unless a restriction rejects
/// them. Internal dependencies are checked in the same way: an allowed-layer
/// list must include the current layer to permit access within it.
///
/// Only declarations assigned to a layer are checked as dependency sources.
/// Imported targets outside all declared layers produce findings by default;
/// [consideringOnlyDependenciesInLayers] excludes those targets from the check.
///
/// Checks actual uses of imported types, top-level functions, getters, setters,
/// variables and extension members, rather than every written import. An unused
/// import produces no dependency finding. Targets must be available in the
/// imported project; consultation-only SDK/package libraries are not layers.
final class HeimdallLayers {
  final _configuration = LayerConfiguration();

  /// Starts defining a layer named [name].
  ///
  /// When path patterns overlap, the first declared matching layer wins.
  /// Complete the definition with `definedBy(...)`; [whereLayer] alone does not
  /// define paths or check that a named layer exists.
  HeimdallLayerDefinition layer(String name) => HeimdallLayerDefinition.internal(this, _configuration, name);

  /// Ignores dependencies whose target is not assigned to any declared layer.
  ///
  /// For example, if only `domain/**` and `application/**` are declared,
  /// dependencies on `shared/**` are ignored. Restrictions between declared
  /// layers, including internal dependencies, continue to apply.
  /// Use [consideringAllDependencies] to restore the default target scope.
  HeimdallLayers consideringOnlyDependenciesInLayers() {
    _configuration.onlyDependenciesInLayers = true;
    return this;
  }

  /// Reports dependencies whose target is outside all declared layers.
  ///
  /// This is the default target scope. Such dependencies produce findings even
  /// when no access restriction was added to their source layer. Sources outside
  /// all declared layers are excluded in both scope modes.
  HeimdallLayers consideringAllDependencies() {
    _configuration.onlyDependenciesInLayers = false;
    return this;
  }

  /// Starts defining access rules for layer [name].
  ///
  /// `mayOnlyAccess...` methods restrict the destinations this layer can use;
  /// `mayOnlyBeAccessedBy...` methods restrict the sources that can use this layer.
  /// Restrictions accumulate across calls and apply to internal dependencies too.
  HeimdallLayerGate whereLayer(String name) => HeimdallLayerGate.internal(this, _configuration, name);

  /// Builds the layer architecture rule.
  ///
  /// Rules share this builder's configuration. Later layer definitions, access
  /// constraints and dependency-scope changes remain visible when checking them.
  ///
  /// The report's `checkedCount` counts declarations assigned to layers. A layer
  /// with no declarations does not fail independently; with no assigned
  /// declarations at all, the rule follows the usual empty-selection policy.
  ///
  /// Findings identify the import introducing the dependency, including the
  /// owning library's import when a reference occurs in a `part` file. Repeated
  /// references from one declaration through the same directive and conditional
  /// URI branch to the same destination layer produce one finding, even if
  /// several constraints reject them. Another source declaration can produce its
  /// own finding for the same import.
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
