import 'dart:async';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/core/freeze/finding_paths.dart';
import 'package:heimdall_test/src/core/freeze/freeze_identity.dart';
import 'package:heimdall_test/src/core/freeze/freeze_matching.dart';
import 'package:heimdall_test/src/core/freeze/freeze_store.dart';

/// Reports violations that exceed a rule's recorded baseline.
///
/// The first writable check records current occurrences and still returns them.
/// Later checks suppress accepted occurrences, including composite findings with
/// fewer causes. Accepting one occurrence never hides a second. New causes and
/// violations are not auto-accepted.
///
/// Supply [storePath] for a JSON file or [store] for another storage backend.
/// Each independently checked rule needs its own baseline. Changes to identity
/// settings require regenerating and reviewing that baseline.
final class FreezingHeimdallRule<T> {
  /// Configures baseline matching without reading or writing storage.
  ///
  /// Supply exactly one of [storePath] and [store]. A custom [identityProvider]
  /// requires [identityVersion]; diagnostic overrides also require a provider.
  /// Invalid combinations and empty identifiers throw [ArgumentError].
  FreezingHeimdallRule(
    this.rule, {
    this.storePath,
    FreezeBaselineStore? store,
    this.ruleId = 'default',
    this.algorithm = FreezeAlgorithm.tokens,
    this.updateMode = FreezeUpdateMode.pruneResolved,
    this.createIfMissing = true,
    this.ignoreComments = true,
    this.ignoreWhitespace = true,
    this.onMissingIdentity = FreezeIdentityFallback.ignoreLocation,
    Map<String, FreezeAlgorithm> algorithmsByDiagnostic = const {},
    this.identityProvider,
    this.identityVersion,
  }) : store = _resolveStore(storePath, store),
       algorithmsByDiagnostic = Map.unmodifiable(algorithmsByDiagnostic) {
    if (ruleId.trim().isEmpty) {
      throw ArgumentError.value(ruleId, 'ruleId', 'must not be empty');
    }

    if (algorithmsByDiagnostic.keys.any((id) => id.trim().isEmpty)) {
      throw ArgumentError('algorithmsByDiagnostic keys must not be empty.');
    }

    if (algorithmsByDiagnostic.isNotEmpty && identityProvider == null) {
      throw ArgumentError(
        'algorithmsByDiagnostic requires an identityProvider supplying diagnostic IDs.',
      );
    }

    final hasProvider = identityProvider != null;
    final hasVersion = identityVersion != null;
    final hasEmptyVersion = identityVersion != null && identityVersion!.trim().isEmpty;

    if (hasProvider != hasVersion || hasEmptyVersion) {
      throw ArgumentError(
        'A custom identityProvider requires a nonempty identityVersion, and vice versa.',
      );
    }
  }

  /// Rule whose findings are frozen.
  final HeimdallRule<T> rule;

  /// JSON file selected by the caller, or null when [store] was supplied.
  ///
  /// Relative paths use the process working directory; finding paths do not.
  final String? storePath;

  /// Storage used by [check]. A [storePath] selects [JsonFileFreezeStore].
  final FreezeBaselineStore store;

  /// Stable name recorded in the baseline to detect accidental rule reuse.
  final String ruleId;

  /// Matching strategy for findings without a diagnostic-specific override.
  final FreezeAlgorithm algorithm;

  /// Controls writes and removal of resolved occurrences.
  ///
  /// Pruning requires the original scan root, no parse errors and no active
  /// global ignores. The default also requires every originally scanned file.
  /// [FreezeUpdateMode.pruneMissingFiles] trusts the imported file set
  /// as complete, treating missing files as removed and updating the saved scope.
  final FreezeUpdateMode updateMode;

  /// Allow the first writable check to create a missing baseline.
  final bool createIfMissing;

  /// Ignore comments in token and structural expression comparisons.
  final bool ignoreComments;

  /// Ignore whitespace between tokens, preserving literal contents.
  final bool ignoreWhitespace;

  /// Policy when an algorithm lacks required source or symbol context.
  final FreezeIdentityFallback onMissingIdentity;

  /// Algorithm overrides keyed by custom [FreezeIdentity.diagnosticId].
  final Map<String, FreezeAlgorithm> algorithmsByDiagnostic;

  /// Optional metadata provider, independent of the diagnostic model.
  final FreezeIdentityProvider? identityProvider;

  /// Version of custom provider logic, persisted to detect identity changes.
  final String? identityVersion;

  /// Returns the original report with known occurrences removed.
  ///
  /// Preserves selected-item counts and finding locations. Malformed baselines,
  /// changed identity settings and missing required source context throw before
  /// a write. An unchanged baseline is not rewritten.
  HeimdallReport check(HeimdallProject project) {
    final paths = FindingPaths(project);
    final codec = FreezeStore(store, _configuration);
    final baseline = codec.read();

    if (baseline == null && (!createIfMissing || updateMode == FreezeUpdateMode.readOnly)) {
      throw StateError(
        'Freeze baseline does not exist: ${store.description}. Create and review it before this check.',
      );
    }

    final hasGlobalIgnores = HeimdallConfiguration.ignoredViolationPatterns.isNotEmpty;
    final report = rule.check(project);
    final identities = FreezeIdentityResolver(
      project,
      paths: paths,
      algorithm: algorithm,
      algorithmsByDiagnostic: algorithmsByDiagnostic,
      ignoreComments: ignoreComments,
      ignoreWhitespace: ignoreWhitespace,
      onMissingIdentity: onMissingIdentity,
      identityProvider: identityProvider,
    );

    final current = report.findings.map(identities.entryFor).toList();
    final match = const FreezeMatcher().match(current, baseline?.entries);
    final newFindings = [
      for (var index = 0; index < report.findings.length; index++)
        if (!match.accepted.contains(index)) report.findings[index],
    ];

    _updateBaseline(
      codec,
      baseline: baseline,
      next: match.next,
      project: project,
      paths: paths,
      hasGlobalIgnores: hasGlobalIgnores,
    );

    return HeimdallReport.evaluated(
      description: '${report.description} (frozen)',
      checkedCount: report.checkedCount,
      findings: newFindings,
      failOnEmptySelection: report.failOnEmptySelection,
    );
  }

  void _updateBaseline(
    FreezeStore codec, {
    required FreezeBaseline? baseline,
    required Map<String, FreezeEntry> next,
    required HeimdallProject project,
    required FindingPaths paths,
    required bool hasGlobalIgnores,
  }) {
    if (updateMode == FreezeUpdateMode.readOnly) {
      return;
    }

    if (baseline == null) {
      codec.write(next.values.toList(), FreezeScope.fromProject(project, paths));
      return;
    }

    final nextScope = updateMode == FreezeUpdateMode.pruneMissingFiles ? FreezeScope.fromProject(project, paths) : baseline.scope;
    final sameScope =
        nextScope.root == baseline.scope.root &&
        nextScope.files.length == baseline.scope.files.length &&
        nextScope.files.containsAll(baseline.scope.files);
    if (_sameEntries(baseline.entries, next) && sameScope) {
      return;
    }

    final reason = _pruneSkipReason(baseline.scope, project, paths, hasGlobalIgnores: hasGlobalIgnores);
    if (reason == null) {
      codec.write(next.values.toList(), nextScope);
    } else {
      Zone.current.print(
        '[heimdall_test] WARNING: Freeze baseline "$ruleId" (${store.description}): '
        'pruning skipped because $reason. Existing entries were preserved.',
      );
    }
  }

  // A finding can depend on other files (layers, inheritance, imports).
  // The default requires the original file coverage. The opt-in mode treats
  // the current snapshot as complete; both require a valid root and analysis.
  String? _pruneSkipReason(
    FreezeScope scope,
    HeimdallProject project,
    FindingPaths paths, {
    required bool hasGlobalIgnores,
  }) {
    if (hasGlobalIgnores || HeimdallConfiguration.ignoredViolationPatterns.isNotEmpty) {
      return 'global ignore patterns are active';
    }

    if (project.parseErrors.isNotEmpty) {
      return 'the imported project has parse errors';
    }

    if (scope.root != paths.scopeRoot) {
      return 'the scan root changed from "${scope.root}" to "${paths.scopeRoot}"';
    }

    if (updateMode == FreezeUpdateMode.pruneMissingFiles) {
      return null;
    }

    final coveredFiles = project.files.map((file) => paths.relative(file.absolutePath)).toSet();
    if (scope.covers(paths.scopeRoot, coveredFiles)) {
      return null;
    }

    final missingFiles = scope.files.difference(coveredFiles).toList()..sort();
    return '${missingFiles.length} file(s) from the original scope "${scope.root}" were not imported: ${missingFiles.join(', ')}. '
        'Deletion cannot be distinguished from a partial import';
  }

  Map<String, Object?> get _configuration => {
    'ruleId': ruleId,
    'algorithm': algorithm.name,
    'ignoreComments': ignoreComments,
    'ignoreWhitespace': ignoreWhitespace,
    'onMissingIdentity': onMissingIdentity.name,
    'identityVersion': identityVersion,
    'algorithmsByDiagnostic': {
      for (final id in algorithmsByDiagnostic.keys.toList()..sort()) id: algorithmsByDiagnostic[id]!.name,
    },
  };

  bool _sameEntries(List<FreezeEntry> known, Map<String, FreezeEntry> next) =>
      known.length == next.length &&
      known.every(
        (entry) => next[entry.key]?.count == entry.count && next[entry.key]?.filePath == entry.filePath,
      );
}

/// Adds configurable freezing to every executable rule.
extension FreezingHeimdallRuleExtension<T> on HeimdallRule<T> {
  /// Records known violations so subsequent checks report only new occurrences.
  ///
  /// ```dart
  /// final frozen = rule.freeze(
  ///   storePath: '.heimdall/architecture.json',
  ///   algorithm: FreezeAlgorithm.structural,
  /// );
  /// frozen.check(project).assertNoFindings();
  /// ```
  ///
  /// The initial writable check still reports the findings it records. Use
  /// [store] instead of [storePath] to provide storage without filesystem IO.
  FreezingHeimdallRule<T> freeze({
    String? storePath,
    FreezeBaselineStore? store,
    String ruleId = 'default',
    FreezeAlgorithm algorithm = FreezeAlgorithm.tokens,
    FreezeUpdateMode updateMode = FreezeUpdateMode.pruneResolved,
    bool createIfMissing = true,
    bool ignoreComments = true,
    bool ignoreWhitespace = true,
    FreezeIdentityFallback onMissingIdentity = FreezeIdentityFallback.ignoreLocation,
    Map<String, FreezeAlgorithm> algorithmsByDiagnostic = const {},
    FreezeIdentityProvider? identityProvider,
    String? identityVersion,
  }) => FreezingHeimdallRule(
    this,
    storePath: storePath,
    store: store,
    ruleId: ruleId,
    algorithm: algorithm,
    updateMode: updateMode,
    createIfMissing: createIfMissing,
    ignoreComments: ignoreComments,
    ignoreWhitespace: ignoreWhitespace,
    onMissingIdentity: onMissingIdentity,
    algorithmsByDiagnostic: algorithmsByDiagnostic,
    identityProvider: identityProvider,
    identityVersion: identityVersion,
  );
}

FreezeBaselineStore _resolveStore(String? path, FreezeBaselineStore? store) {
  if ((path == null) == (store == null)) {
    throw ArgumentError('Supply exactly one of storePath or store.');
  }

  if (path != null && path.trim().isEmpty) {
    throw ArgumentError.value(path, 'storePath', 'must not be empty');
  }

  return store ?? JsonFileFreezeStore(path!);
}
