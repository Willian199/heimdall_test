import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/core/behavior_rule/freeze_identity.dart';
import 'package:heimdall_test/src/core/behavior_rule/freeze_store.dart';
import 'package:heimdall_test/src/core/finding_paths.dart';

/// Reports violations that exceed a rule's recorded baseline.
///
/// The first writable check records current occurrences and still returns them.
/// Later checks suppress only the recorded count for each identity: accepting
/// one occurrence never hides a second. New violations are not auto-accepted.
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
    this.onMissingIdentity = FreezeIdentityFallback.exactLocation,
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
      throw ArgumentError('algorithmsByDiagnostic requires an identityProvider supplying diagnostic IDs.');
    }
    if ((identityProvider == null) != (identityVersion == null) || identityVersion != null && identityVersion!.trim().isEmpty) {
      throw ArgumentError('A custom identityProvider requires a nonempty identityVersion, and vice versa.');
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
  /// Pruning requires the original scan root and every originally scanned file.
  /// Missing files, parse errors anywhere in the project, partial scans and
  /// active global ignores do not establish a fix.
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
    final writable = updateMode == FreezeUpdateMode.pruneResolved;
    if (baseline == null && (!createIfMissing || !writable)) {
      throw StateError('Freeze baseline does not exist: ${store.description}. Create and review it before this check.');
    }
    final hasGlobalIgnores = HeimdallConfiguration.ignoredViolationPatterns.isNotEmpty;
    final report = rule.check(project);
    final known = baseline?.entries;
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
    final remaining = {for (final entry in known ?? <FreezeEntry>[]) entry.key: entry.count};
    final next = <String, FreezeEntry>{};
    final newFindings = <HeimdallValidationInfo>[];
    for (final finding in report.findings) {
      final entry = identities.entryFor(finding);
      final available = remaining[entry.key] ?? 0;
      if (available == 0) {
        newFindings.add(finding);
      } else {
        remaining[entry.key] = available - 1;
      }
      if (writable && (known == null || available > 0)) {
        next.update(entry.key, (previous) => previous.withCount(previous.count + 1), ifAbsent: () => entry);
      }
    }
    if (writable && (baseline == null || !_sameEntries(baseline.entries, next))) {
      if (baseline == null) {
        codec.write(next.values.toList(), FreezeScope.fromProject(project, paths));
      } else {
        // A finding in one file can depend on other files (layers, inheritance,
        // imports). Prune only after reevaluating the original analysis scope.
        final canPrune =
            !hasGlobalIgnores &&
            HeimdallConfiguration.ignoredViolationPatterns.isEmpty &&
            project.parseErrors.isEmpty &&
            baseline.scope.covers(paths.scopeRoot, project.files.map((file) => paths.relative(file.absolutePath)).toSet());
        if (canPrune && !_sameEntries(baseline.entries, next)) {
          codec.write(next.values.toList(), baseline.scope);
        }
      }
    }
    return report.withFindings(newFindings, description: '${report.description} (frozen)');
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
      known.length == next.length && known.every((entry) => next[entry.key]?.count == entry.count && next[entry.key]?.filePath == entry.filePath);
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
    FreezeIdentityFallback onMissingIdentity = FreezeIdentityFallback.exactLocation,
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
