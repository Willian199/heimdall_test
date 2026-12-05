import 'package:heimdall_test/src/core.dart';
import 'package:heimdall_test/src/library/layers/heimdall_layer_definition.dart';
import 'package:heimdall_test/src/library/layers/heimdall_layer_gate.dart';
import 'package:heimdall_test/src/library/layers/layer_configuration.dart';
import 'package:heimdall_test/src/library/layers/layer_rule_evaluator.dart';
import 'package:heimdall_test/src/util/enum/layer_dependency_scope.dart';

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
/// Only imported sources assigned to conventional layers are checked.
/// Imported targets outside all declared layers produce findings by default;
/// [consideringOnlyDependenciesInLayers] excludes those targets from the check.
///
/// Checks actual uses of imported types, top-level functions, getters, setters,
/// variables and extension members, rather than every written import. An unused
/// import of an imported target produces no dependency finding.
/// [consideringAllDependencies] and [consideringOnlyDependenciesInLayers] also
/// check import paths for non-imported local targets inside the imported root,
/// without reading them. Those targets can be classified with
/// `definedByDependencyPaths`; unmatched targets produce undeclared-layer
/// findings only in [consideringAllDependencies]. Consultation-only SDK/package
/// libraries are not layers.
/// Fallback also traverses exports of imported barrels, combining `show`/`hide`.
/// The route is evidence even without symbol use; missing targets are not read.
final class HeimdallLayers {
  final _configuration = LayerConfiguration();

  /// Starts defining a layer named [name].
  ///
  /// When path patterns overlap, the first declared matching layer wins.
  /// Complete the definition with `definedBy(...)` for imported files or
  /// `definedByDependencyPaths(...)` for fallback targets. [whereLayer] alone
  /// does not define paths. Each layer must match a file or fallback dependency
  /// of its definition kind, unless `allowEmpty()` precedes its definition.
  /// Each name can be registered only once across both definition methods.
  HeimdallLayerDefinition layer(String name) => HeimdallLayerDefinition.internal(this, _configuration, name);

  /// Ignores dependencies whose target is not assigned to any declared layer.
  ///
  /// For example, if only `domain/**` and `application/**` are declared,
  /// dependencies on `shared/**` are ignored. Restrictions between declared
  /// layers, including internal dependencies, continue to apply.
  /// Also checks non-imported local import paths inside the imported root when
  /// they match a `definedByDependencyPaths` layer. Unmatched paths are ignored.
  /// An unused import of a fallback target can produce a finding; already
  /// imported targets retain the actual-use analysis.
  /// Follows exports of imported barrels with combined import/export `show` and
  /// `hide` filters. A visible route to a missing target is path evidence even
  /// when the barrel import is unused or the export has no `show` list.
  /// Use [consideringOnlyImportedDependencies] to restore the default scope.
  HeimdallLayers consideringOnlyDependenciesInLayers() {
    _configuration.dependencyScope = LayerDependencyScope.declaredLayers;
    return this;
  }

  /// Checks only imported targets, including those outside declared layers.
  ///
  /// This is the default target scope. Such dependencies produce findings even
  /// when no access restriction was added to their source layer. Sources outside
  /// all declared layers are excluded in every scope mode. Import-path fallback
  /// layers are not valid in this scope.
  HeimdallLayers consideringOnlyImportedDependencies() {
    _configuration.dependencyScope = LayerDependencyScope.importedFiles;
    return this;
  }

  /// Checks imported targets and non-imported local import paths inside the root.
  ///
  /// Missing or excluded targets are never read, parsed or checked for existence.
  /// Each eligible import branch is classified using `definedByDependencyPaths`
  /// layers. Unmatched targets produce undeclared-layer findings even without
  /// explicit restrictions or fallback layer definitions. Paths outside the
  /// imported root, SDK imports and external packages are ignored by fallback.
  ///
  /// An unused import can produce a fallback finding. Already imported targets
  /// retain the actual-use analysis and never enter fallback layers.
  /// Follows exports of imported barrels with combined import/export `show` and
  /// `hide` filters. A visible route to a missing target is path evidence even
  /// when the barrel import is unused or the export has no `show` list.
  HeimdallLayers consideringAllDependencies() {
    _configuration.dependencyScope = LayerDependencyScope.projectFiles;
    return this;
  }

  /// Starts defining access rules for layer [name].
  ///
  /// `mayOnlyAccess...` methods restrict the destinations this layer can use;
  /// `mayOnlyBeAccessedBy...` methods restrict the sources that can use this layer.
  /// Restrictions accumulate across calls and apply to internal dependencies too.
  /// Fallback layers can only be destinations. Restrictions requiring them as
  /// sources throw [StateError] when the rule is checked.
  HeimdallLayerGate whereLayer(String name) => HeimdallLayerGate.internal(this, _configuration, name);

  /// Builds the layer architecture rule.
  ///
  /// Rules share this builder's configuration. Later layer definitions, access
  /// constraints and dependency-scope changes remain visible when checking them.
  ///
  /// Checks the project once, so the report's `checkedCount` is one. Reports
  /// a finding for each required layer matching no imported files, including
  /// its name, patterns and the imported root. Files without declarations count
  /// as matches. A builder without any defined layers also produces a finding.
  ///
  /// No declarations are required when all layers are optional or matching
  /// files contain only directives. The rule's `allowEmpty()` and the global
  /// empty-selection setting do not bypass the required-layer validation;
  /// use the layer definition's `allowEmpty()`.
  ///
  /// Findings identify the import introducing the dependency, including the
  /// owning library's import when a reference occurs in a `part` file. Repeated
  /// references from one declaration through the same directive and conditional
  /// URI branch to the same destination layer produce one finding, even if
  /// several constraints reject them. Another source declaration can produce its
  /// own finding for the same import.
  ///
  /// Fallback imports are checked once per source file, directive, URI branch,
  /// final target path and destination layer, including import-only files.
  /// Equivalent barrel routes to a target are deduplicated; distinct final
  /// targets remain separate. Findings show the export URI chain at the source
  /// import's location. Required fallback layers must receive an eligible
  /// dependency unless `allowEmpty()` was used. Invalid fallback scopes or
  /// source roles throw [StateError] before
  /// any findings are evaluated, including when the layer allows empty matches.
  HeimdallRule<HeimdallProject> asRule() {
    final evaluator = LayerRuleEvaluator(_configuration);
    return HeimdallRule(
      descriptionPrefix: 'Heimdall layer sight',
      selector: (project) => [project],
      predicate: const HeimdallPredicate(
        'imported project',
        _alwaysLayerCandidate,
      ),
      condition: HeimdallCondition('satisfy layer constraints', (item, project) {
        _configuration.validate();
        final pathDependencies = evaluator.pathDependencies(project).toList();
        final matchedDependencyLayers = pathDependencies.map((dependency) => dependency.targetLayer).whereType<String>().toSet();
        final findings = [
          ..._emptyLayerFindings(project, matchedDependencyLayers),
          for (final declaration in evaluator.selectDeclarations(project)) ...evaluator.checkDeclaration(declaration, project).findings,
          ...evaluator.checkPathDependencies(pathDependencies),
        ];
        return HeimdallFindings(
          subject: item,
          passed: findings.isEmpty,
          findings: findings,
        );
      }),
    );
  }

  Iterable<HeimdallValidationInfo> _emptyLayerFindings(HeimdallProject project, Set<String> matchedDependencyLayers) sync* {
    if (_configuration.layers.isEmpty) {
      yield const HeimdallValidationInfo(
        message: 'No layers have been defined. Use layer(name).definedBy(...) before checking a layer rule.',
      );
      return;
    }

    for (final entry in _configuration.layers.entries) {
      if (entry.value.allowsEmpty) {
        continue;
      }
      if (entry.value.usesDependencyPaths) {
        if (!matchedDependencyLayers.contains(entry.key)) {
          yield HeimdallValidationInfo(
            message:
                'Dependency layer "${entry.key}" matched no eligible fallback dependencies. '
                'Patterns: ${entry.value.pathPatterns}. Imported root: "${project.rootPath}". '
                'Use layer(name).allowEmpty().definedByDependencyPaths(...) for an optional layer.',
          );
        }
        continue;
      }
      final matchesFile = project.files.any(
        (file) => entry.value.pathPatterns.any((pattern) => pathMatches(file.relativePath, pattern)),
      );
      if (!matchesFile) {
        yield HeimdallValidationInfo(
          message:
              'Layer "${entry.key}" matched no imported files. '
              'Patterns: ${entry.value.pathPatterns}. Imported root: "${project.rootPath}". '
              'Check the patterns and importer exclusions, '
              'or use layer(name).allowEmpty().definedBy(...) for an optional layer.',
        );
      }
    }
  }
}

bool _alwaysLayerCandidate(HeimdallProject item, HeimdallProject _) => true;
