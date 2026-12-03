import 'package:heimdall_test/src/library/layers/heimdall_layers.dart';
import 'package:heimdall_test/src/library/layers/layer_configuration.dart';
import 'package:heimdall_test/src/library/layers/layer_constraint.dart';
import 'package:meta/meta.dart';

/// Adds dependency restrictions to the layer selected by `whereLayer`.
///
/// For a dependency `Application -> Domain`, an access restriction on
/// `Application` checks the destination; a be-accessed-by restriction on `Domain`
/// checks the source. Neither direction imposes a restriction in the reverse
/// direction. Restrictions do not require dependencies to exist.
///
/// "Itself" means the selected layer, not an individual class or object. For
/// example, `User` using an imported `UserId` is an internal dependency when both
/// declarations belong to `Domain`. Unused imports of already imported targets
/// do not count as dependencies. In `consideringAllDependencies()` and
/// `consideringOnlyDependenciesInLayers()`, non-imported local targets inside
/// the root use their import path as evidence instead. The same access
/// constraints apply to those fallback dependencies.
/// Export routes through imported barrels also provide path evidence, combining
/// import/export `show`/`hide` without requiring symbol use in the source.
///
/// Layers defined by `definedByDependencyPaths` can only be destinations.
/// Incoming restrictions on them can list conventional source layers. Outgoing
/// restrictions on fallback layers, incoming lists containing fallback sources,
/// and their `Itself` restrictions throw [StateError] during rule checking.
///
/// Each call adds a restriction. A dependency must satisfy all applicable source
/// and destination restrictions, regardless of the order in which they are added.
/// Calls return the originating [HeimdallLayers] builder to continue the rule.
/// Supplied layer-name lists are copied; later caller mutations do not change
/// registered restrictions or the source-role validation of fallback layers.
///
/// These methods restrict access between declared layers. References to imported
/// declarations outside those layers produce findings by default; use
/// [HeimdallLayers.consideringOnlyDependenciesInLayers] to ignore those targets.
///
/// The examples below use a builder with these layer definitions:
///
/// ```dart
/// final layers = Heimdall.layers()
///     .layer('Domain').definedBy(['domain/**'])
///     .layer('Application').definedBy(['application/**'])
///     .layer('Infrastructure').definedBy(['data/**']);
/// ```
final class HeimdallLayerGate {
  /// Creates an access step sharing its originating builder's configuration.
  @internal
  HeimdallLayerGate.internal(this._builder, this._configuration, this._name);

  final HeimdallLayers _builder;
  final LayerConfiguration _configuration;
  final String _name;

  /// Restricts this layer's dependencies to the layers in [layerNames].
  ///
  /// The selected layer must also appear in [layerNames] to permit internal
  /// dependencies. An empty list has the same effect as [mayNotAccessAnyLayer].
  /// This method does not restrict which layers can depend on the selected layer.
  ///
  /// ```dart
  /// layers.whereLayer('Application')
  ///     .mayOnlyAccessLayers(['Application', 'Domain']);
  /// ```
  ///
  /// Allows `Application -> Application` and `Application -> Domain`; rejects
  /// `Application -> Infrastructure`. Other applicable restrictions still apply.
  HeimdallLayers mayOnlyAccessLayers(List<String> layerNames) {
    _configuration.constraints.add(LayerConstraint.onlyAccess(_name, List.unmodifiable(layerNames)));
    return _builder;
  }

  /// Restricts this layer's dependencies to declarations in the same layer.
  ///
  /// Equivalent to [mayOnlyAccessLayers] with only the selected layer's name.
  /// This method does not restrict which other layers can depend on this layer.
  ///
  /// ```dart
  /// layers.whereLayer('Domain').mayOnlyAccessItself();
  /// ```
  ///
  /// Allows `Domain -> Domain`; rejects `Domain -> Application`. An incoming
  /// dependency such as `Application -> Domain` is unaffected by this restriction.
  HeimdallLayers mayOnlyAccessItself() {
    _configuration.constraints.add(LayerConstraint.onlyAccess(_name, [_name]));
    return _builder;
  }

  /// Rejects dependencies from this layer to declarations in the same layer.
  ///
  /// Dependencies to other declared layers remain subject to other restrictions.
  /// Unlike [mayNotAccessAnyLayer], this method rejects only internal access.
  ///
  /// ```dart
  /// layers.whereLayer('Domain').mayNotAccessItself();
  /// ```
  ///
  /// Rejects `Domain -> Domain`, including a `User` using an imported `UserId`.
  /// This restriction leaves `Domain -> Application` and `Application -> Domain`
  /// unaffected. [mayNotBeAccessedByItself] rejects the same internal dependencies.
  HeimdallLayers mayNotAccessItself() {
    _configuration.constraints.add(LayerConstraint.denyAccess(_name, [_name]));
    return _builder;
  }

  /// Rejects every dependency from this layer to a declared layer.
  ///
  /// Includes dependencies within the selected layer. Use [mayOnlyAccessItself]
  /// to allow internal dependencies while rejecting access to other layers.
  /// This method does not restrict which other layers can depend on this layer.
  ///
  /// ```dart
  /// layers.whereLayer('Domain').mayNotAccessAnyLayer();
  /// ```
  ///
  /// Rejects both `Domain -> Domain` and `Domain -> Application`.
  HeimdallLayers mayNotAccessAnyLayer() {
    _configuration.constraints.add(LayerConstraint.onlyAccess(_name, const []));
    return _builder;
  }

  /// Restricts dependencies on this layer to sources in [layerNames].
  ///
  /// The selected layer must also appear in [layerNames] to permit internal
  /// dependencies. An empty list has the same effect as
  /// [mayNotBeAccessedByAnyLayer]. This method does not restrict which other
  /// layers the selected layer can depend on.
  ///
  /// ```dart
  /// layers.whereLayer('Domain')
  ///     .mayOnlyBeAccessedByLayers(['Domain', 'Application']);
  /// ```
  ///
  /// Allows `Domain -> Domain` and `Application -> Domain`; rejects
  /// `Infrastructure -> Domain`. Other applicable restrictions still apply.
  HeimdallLayers mayOnlyBeAccessedByLayers(List<String> layerNames) {
    _configuration.constraints.add(LayerConstraint.onlyBeAccessedBy(_name, List.unmodifiable(layerNames)));
    return _builder;
  }

  /// Restricts dependencies on this layer to sources in the same layer.
  ///
  /// Equivalent to [mayOnlyBeAccessedByLayers] with only the selected layer's name.
  /// This method does not restrict which other layers this layer can depend on.
  ///
  /// ```dart
  /// layers.whereLayer('Domain').mayOnlyBeAccessedByItself();
  /// ```
  ///
  /// Allows `Domain -> Domain`; rejects `Application -> Domain`. An outgoing
  /// dependency such as `Domain -> Application` is unaffected by this restriction.
  HeimdallLayers mayOnlyBeAccessedByItself() {
    _configuration.constraints.add(LayerConstraint.onlyBeAccessedBy(_name, [_name]));
    return _builder;
  }

  /// Rejects dependencies on this layer from declarations in the same layer.
  ///
  /// Dependencies from other declared layers remain subject to other restrictions.
  /// This is the incoming form of [mayNotAccessItself]; both methods reject the
  /// same internal dependencies. Neither method isolates this layer from others.
  ///
  /// ```dart
  /// layers.whereLayer('Domain').mayNotBeAccessedByItself();
  /// ```
  ///
  /// Rejects `Domain -> Domain`. This restriction leaves `Application -> Domain`
  /// and `Domain -> Application` unaffected.
  HeimdallLayers mayNotBeAccessedByItself() {
    _configuration.constraints.add(LayerConstraint.denyBeAccessedBy(_name, [_name]));
    return _builder;
  }

  /// Rejects every dependency on this layer from a declared layer.
  ///
  /// Includes dependencies within the selected layer. Use
  /// [mayOnlyBeAccessedByItself] to allow internal dependencies while rejecting
  /// access from other layers. This method does not restrict which other layers
  /// the selected layer can depend on.
  ///
  /// ```dart
  /// layers.whereLayer('Domain').mayNotBeAccessedByAnyLayer();
  /// ```
  ///
  /// Rejects both `Domain -> Domain` and `Application -> Domain`.
  HeimdallLayers mayNotBeAccessedByAnyLayer() {
    _configuration.constraints.add(LayerConstraint.onlyBeAccessedBy(_name, const []));
    return _builder;
  }
}
