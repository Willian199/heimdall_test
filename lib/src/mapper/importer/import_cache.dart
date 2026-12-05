import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';

/// Process-local cache for imported Heimdall projects.
///
/// The key includes the normalized root, file options and consultation options.
final class HeimdallImportCache {
  HeimdallImportCache._();

  static final Map<_ImportCacheKey, HeimdallProject> _projects = {};

  /// Returns a cached project for [rootPath] and [importOptions], when present.
  /// [rootPath] must already be an absolute, normalized scan directory.
  /// [importOptions] identify the file filters and [referenceOptions] identify
  /// the library allowlist and SDK configuration. Returns null for a cache miss;
  /// it does not inspect the filesystem for changes to a stored snapshot.
  static HeimdallProject? read({
    required String rootPath,
    required List<ImportOption> importOptions,
    required ReferenceImportOptions referenceOptions,
  }) {
    return _projects[_ImportCacheKey(
      rootPath: rootPath,
      importOptionsKey: _importOptionsKey(importOptions),
      referenceOptionsKey: referenceOptions.cacheKey,
    )];
  }

  /// Stores [project] for [rootPath] and [importOptions].
  /// [rootPath], [importOptions] and [referenceOptions] must describe the import
  /// that produced [project]. Replaces the matching entry without changing any
  /// previously returned project object. The cache retains this snapshot until
  /// it is replaced or [clear] is called.
  static void write({
    required String rootPath,
    required List<ImportOption> importOptions,
    required ReferenceImportOptions referenceOptions,
    required HeimdallProject project,
  }) {
    _projects[_ImportCacheKey(
          rootPath: rootPath,
          importOptionsKey: _importOptionsKey(importOptions),
          referenceOptionsKey: referenceOptions.cacheKey,
        )] =
        project;
  }

  /// Clears every stored snapshot, across all roots and configurations.
  /// Existing project objects held by callers remain valid.
  static void clear() => _projects.clear();
}

String _importOptionsKey(List<ImportOption> options) {
  return options
      .map((option) {
        final key = option.cacheKey;
        return '${key.length}:$key';
      })
      .join('|');
}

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

  @override
  bool operator ==(Object other) {
    return other is _ImportCacheKey &&
        other.rootPath == rootPath &&
        other.importOptionsKey == importOptionsKey &&
        other.referenceOptionsKey == referenceOptionsKey;
  }

  @override
  int get hashCode => Object.hash(rootPath, importOptionsKey, referenceOptionsKey);
}
