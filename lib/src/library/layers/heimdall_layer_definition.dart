import 'package:heimdall_test/src/library/layers/heimdall_layers.dart';
import 'package:heimdall_test/src/library/layers/layer_configuration.dart';
import 'package:meta/meta.dart';

/// Fluent step used to assign path patterns to a layer.
///
/// Obtained from `Heimdall.layers().layer(name)`. Calling [definedBy] registers
/// the layer and returns the same builder so definitions and access restrictions
/// can be chained. Naming a layer alone does not assign files to it.
final class HeimdallLayerDefinition {
  /// Creates a definition step sharing its originating builder's configuration.
  @internal
  HeimdallLayerDefinition.internal(this._builder, this._configuration, this._name);

  final HeimdallLayers _builder;
  final LayerConfiguration _configuration;
  final String _name;
  List<String> _pathPatterns = const [];
  bool _allowsEmpty = false;

  /// Patterns assigned to this layer by [definedBy].
  @internal
  List<String> get pathPatterns => _pathPatterns;

  /// Whether this layer's patterns may match no imported files.
  @internal
  bool get allowsEmpty => _allowsEmpty;

  /// Allows this layer's patterns to match no imported files.
  ///
  /// Layers require at least one matching file by default. Call this before
  /// [definedBy] to make only this layer optional. Dependency restrictions still
  /// apply whenever its files exist.
  ///
  /// ```dart
  /// Heimdall.layers()
  ///     .layer('Infrastructure')
  ///     .allowEmpty()
  ///     .definedBy(['data/**']);
  /// ```
  HeimdallLayerDefinition allowEmpty() {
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
  HeimdallLayers definedBy(List<String> pathPatterns) {
    if (_configuration.layers.containsKey(_name)) {
      throw ArgumentError.value(_name, 'name', 'A layer with this name has already been defined.');
    }
    _pathPatterns = List.unmodifiable(pathPatterns);
    _configuration.layers[_name] = this;
    return _builder;
  }
}
