import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';

/// Process-local cache for imported Heimdall projects.
///
/// Entries reuse the entire snapshot for a normalized root, file-filter keys and
/// reference configuration. The file importer calls [read] before discovery and
/// [write] only after direct ownership links have been initialized.
///
/// This cache does not watch files or store individual query results. A project's
/// lazy collections are evaluated by its models when needed. After changing
/// source files, callers must [clear] the cache or import with caching disabled.
final class HeimdallImportCache {
  HeimdallImportCache._();

  static final Map<_ImportCacheKey, HeimdallProject> _projects = {};

  /// Returns a cached project for [rootPath] and [importOptions], when present.
  ///
  /// [rootPath] must already be an absolute, normalized scan directory.
  /// [importOptions] identify the file filters and [referenceOptions] identify
  /// the library allowlist and SDK configuration. Returns null for a cache miss.
  /// It does not inspect the filesystem for changes to a stored snapshot or
  /// evaluate any lazy collections on a cache hit.
  static HeimdallProject? read({
    required String rootPath,
    required List<ImportOption> importOptions,
    required ReferenceImportOptions referenceOptions,
  }) {
    final key = _ImportCacheKey(
      rootPath: rootPath,
      importOptionsKey: _importOptionsKey(importOptions),
      referenceOptionsKey: referenceOptions.cacheKey,
    );
    return _projects[key];
  }

  /// Stores [project] for [rootPath] and [importOptions].
  ///
  /// [rootPath], [importOptions] and [referenceOptions] must describe the import
  /// that produced [project]. Replaces the matching entry without changing any
  /// previously returned project object. The cache retains this snapshot until
  /// it is replaced or [clear] is called. The caller must finish direct ownership
  /// links first. This method neither assembles nor validates the model graph.
  static void write({
    required String rootPath,
    required List<ImportOption> importOptions,
    required ReferenceImportOptions referenceOptions,
    required HeimdallProject project,
  }) {
    final key = _ImportCacheKey(
      rootPath: rootPath,
      importOptionsKey: _importOptionsKey(importOptions),
      referenceOptionsKey: referenceOptions.cacheKey,
    );
    _projects[key] = project;
  }

  /// Clears every stored snapshot, across all roots and configurations.
  ///
  /// Existing project objects held by callers remain valid. A subsequent import
  /// can create a fresh snapshot. Clearing the cache performs no file reads.
  static void clear() => _projects.clear();

  static String _importOptionsKey(List<ImportOption> options) {
    return options
        .map((option) {
          final key = option.cacheKey;
          return '${key.length}:$key';
        })
        .join('|');
  }
}

/// Composite identity for snapshots with the same scan and query configuration.
///
/// The caller supplies an already normalized root. Filter and reference keys
/// describe behavior rather than object identity. All three components must
/// match before a stored project can be reused.
@immutable
final class _ImportCacheKey {
  const _ImportCacheKey({
    required this.rootPath,
    required this.importOptionsKey,
    required this.referenceOptionsKey,
  });

  final String rootPath;
  final String importOptionsKey;
  final String referenceOptionsKey;

  /// Compares the normalized root and both configuration keys by value.
  ///
  /// Entries with different filter or reference behavior remain separate even
  /// when they scan the same directory.
  @override
  bool operator ==(Object other) {
    return other is _ImportCacheKey &&
        other.rootPath == rootPath &&
        other.importOptionsKey == importOptionsKey &&
        other.referenceOptionsKey == referenceOptionsKey;
  }

  /// Hashes the same three components used by equality.
  ///
  /// Keys are immutable, so their map identity stays stable for the entry's life.
  @override
  int get hashCode => Object.hash(rootPath, importOptionsKey, referenceOptionsKey);
}
