import 'package:heimdall_test/src/library/layers/heimdall_layers.dart';
import 'package:heimdall_test/src/library/layers/layer_configuration.dart';
import 'package:meta/meta.dart';

/// Fluent step used to assign path patterns to a layer.
///
/// Obtained from `Heimdall.layers().layer(name)`. Calling [definedBy] or
/// [definedByDependencyPaths] registers the layer and returns the same builder.
/// Naming a layer alone does not assign files or dependency paths to it.
final class HeimdallLayerDefinition {
  /// Creates a definition step sharing its originating builder's configuration.
  @internal
  HeimdallLayerDefinition.internal(this._builder, this._configuration, this._name);

  final HeimdallLayers _builder;
  final LayerConfiguration _configuration;
  final String _name;
  List<String> _pathPatterns = const [];
  bool _allowsEmpty = false;
  bool _usesDependencyPaths = false;

  /// Patterns assigned to this layer's files or fallback dependency paths.
  @internal
  List<String> get pathPatterns => _pathPatterns;

  /// Whether this layer may match no files or eligible fallback dependencies.
  @internal
  bool get allowsEmpty => _allowsEmpty;

  /// Whether this layer classifies only non-imported fallback targets.
  @internal
  bool get usesDependencyPaths => _usesDependencyPaths;

  /// Allows this layer to match no files or eligible fallback dependencies.
  ///
  /// Layers require at least one matching file by default. Call this before
  /// [definedBy] to make only this layer optional. Before
  /// [definedByDependencyPaths], permits no matching fallback dependencies.
  /// Dependency restrictions and configuration validation still apply.
  /// Throws [ArgumentError] if the layer has already been registered; a failed
  /// redefinition must not change an existing layer's required-match behavior.
  ///
  /// ```dart
  /// Heimdall.layers()
  ///     .layer('Infrastructure')
  ///     .allowEmpty()
  ///     .definedBy(['data/**']);
  /// ```
  HeimdallLayerDefinition allowEmpty() {
    _ensureUnregistered();
    _allowsEmpty = true;
    return this;
  }

  /// Assigns declarations to this layer when their file matches any pattern.
  ///
  /// Paths are relative to the imported root. With the default `lib/` import,
  /// `domain/**` includes `lib/domain/user.dart`. Multiple patterns form a union:
  /// `['domain/**', 'shared/contracts/**']` assigns both paths to this layer.
  /// Every declaration in a matched file receives the same layer assignment.
  /// A simple pattern without `/`, `.` or `*` matches a complete path segment:
  /// `domain` selects `domain/user.dart` and `features/domain/user.dart`,
  /// but excludes `domain_models.dart` and `domain_models/user.dart`.
  /// Plain patterns with `/` or `.` require equality with the full relative path:
  /// `domain/user.dart` selects only that file; `domain/models` excludes descendants.
  /// Use `domain/**` to select only descendants of the root's `domain/` directory,
  /// or `**/domain/**` for descendants of a `domain/` directory at any depth.
  ///
  /// `*` stays within one path segment; `**` can include subdirectories. `**/`
  /// also allows zero directory levels, so `data/**/*.dart` includes both
  /// `data/user.dart` and `data/models/user.dart`.
  ///
  /// | Pattern | Files selected with the default `lib/` import |
  /// | --- | --- |
  /// | `*.dart` | Only Dart files directly in `lib/` |
  /// | `**/*.dart` | Dart files in `lib/` and all its subdirectories |
  /// | `data/*.dart` | Dart files directly in `lib/data/` |
  /// | `data/**/*.dart` | Dart files in `lib/data/` and all its subdirectories |
  /// | `data/repositories/**` | All imported files below `lib/data/repositories/` |
  ///
  /// Thus `.layer('Public').definedBy(['*.dart'])` does not capture files under
  /// `domain/`, `data/` or `features/`. Defining it first with `['**/*.dart']`
  /// would capture every imported Dart file before later layers could match it.
  /// The complete pattern syntax
  /// is documented on `pathMatches` in `mapper/importer/path_matcher.dart`.
  ///
  /// If several layers match, the first declared matching layer wins.
  /// Copies [pathPatterns] and registers this layer's name exactly once.
  /// Throws [ArgumentError] if the name is already registered, including when
  /// calling [definedBy] twice on the same definition. Supply all of a layer's
  /// patterns in one call.
  /// An empty list assigns no files. When checking the rule, at least one
  /// pattern must match an imported file unless [allowEmpty] was called.
  /// Patterns do not import excluded files. Files without declarations count
  /// as matches, and overlapping layers can match the same file even though
  /// declarations are assigned only to the first matching layer.
  ///
  /// ```dart
  /// Heimdall.layers()
  ///     .layer('Domain')
  ///     .definedBy(['domain/**', 'shared/contracts/**'])
  ///     .whereLayer('Domain')
  ///     .mayOnlyAccessItself()
  ///     .asRule()
  ///     .check(project)
  ///     .assertNoFindings();
  /// ```
  HeimdallLayers definedBy(List<String> pathPatterns) => _define(pathPatterns, dependencyPaths: false);

  /// Classifies non-imported dependency targets by their import paths.
  ///
  /// Requires `consideringAllDependencies()` or
  /// `consideringOnlyDependenciesInLayers()`. Only the import-path fallback
  /// inside the imported root can assign a target to this layer. Imported
  /// targets are classified exclusively by [definedBy], even when their paths
  /// match these patterns. Targets need not exist and are never read or parsed.
  /// Imported barrels are traversed through their exports, combining import and
  /// export `show`/`hide`. Routes exposing no possible public names are ignored.
  /// The route is evidence even without symbol use or a finite `show` list;
  /// diagnostics include the source import and its export URI chain.
  /// Local read and write entries shadow reexports independently: a local
  /// getter does not hide a reexported setter, and vice versa.
  ///
  /// Uses the same root-relative path patterns as [definedBy]. Among fallback
  /// layers, the first matching definition wins. Requires at least one eligible
  /// fallback dependency unless [allowEmpty] was called before this method.
  ///
  /// This layer can only be a dependency destination. Restrict its incoming
  /// dependencies with `mayOnlyBeAccessedByLayers` or
  /// `mayNotBeAccessedByAnyLayer`. Using it as a source, including in another
  /// layer's incoming restriction list, throws [StateError] during `check()`.
  /// An unused import can produce a finding because its path is the evidence.
  /// Targets outside all declared layers are ignored in
  /// `consideringOnlyDependenciesInLayers()` and reported in
  /// `consideringAllDependencies()`.
  ///
  /// ```dart
  /// Heimdall.layers()
  ///     .layer('Domain').definedBy(['domain/**'])
  ///     .layer('Generated').allowEmpty()
  ///     .definedByDependencyPaths(['**/*.g.dart'])
  ///     .whereLayer('Generated').mayNotBeAccessedByAnyLayer()
  ///     .consideringAllDependencies()
  ///     .asRule();
  /// ```
  HeimdallLayers definedByDependencyPaths(List<String> pathPatterns) => _define(pathPatterns, dependencyPaths: true);

  HeimdallLayers _define(List<String> pathPatterns, {required bool dependencyPaths}) {
    _ensureUnregistered();
    _pathPatterns = List.unmodifiable(pathPatterns);
    _usesDependencyPaths = dependencyPaths;
    _configuration.layers[_name] = this;
    return _builder;
  }

  void _ensureUnregistered() {
    if (_configuration.layers.containsKey(_name)) {
      throw ArgumentError.value(_name, 'name', 'A layer with this name has already been defined.');
    }
  }
}
