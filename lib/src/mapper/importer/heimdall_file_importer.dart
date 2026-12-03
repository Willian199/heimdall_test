import 'dart:io';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:path/path.dart' as p;

/// Imports a Dart source tree into Heimdall's project model.
///
/// Parsing preserves the real analyzer nodes, such as [CompilationUnitMember]
/// and [Directive]. The project associates each top-level declaration with its
/// source file so rules can read paths and locations directly from their subject.
///
/// Example:
/// ```dart
/// final project = const HeimdallFileImporter(
///   importOptions: [ExcludeTestsImportOption()],
/// ).importPath();
///
/// Heimdall.code().shouldParse().check(project).assertNoFindings();
/// ```
final class HeimdallFileImporter {
  /// Creates a Dart source importer.
  ///
  /// [importOptions] is the complete list of filters applied before parsing;
  /// every filter must accept a file. Supplying a list replaces the default
  /// generated-file exclusion rather than adding to it.
  ///
  /// [useCache] defaults to `true`: repeated imports with the same normalized
  /// root, filter keys and reference configuration return the same project
  /// instance. With `false`, each call creates an independent snapshot.
  ///
  /// [referenceOptions] controls which SDK/package sources queries may read
  /// lazily. These sources are not added to the files checked by rules.
  const HeimdallFileImporter({
    this.importOptions = const [ExcludeGeneratedDartImportOption.defaults()],
    this.useCache = true,
    this.referenceOptions = const ReferenceImportOptions.defaults(),
  });

  /// Filters that determine which discovered Dart files enter the project.
  ///
  /// All entries are combined with AND. The default excludes common generated
  /// suffixes. An empty list accepts every discovered Dart file. Package-relative
  /// options receive paths from the package root; other options receive absolute
  /// paths. Keep the supplied configuration stable when reusing cached imports.
  final List<ImportOption> importOptions;

  /// Allowlist and SDK configuration for external type and member queries.
  ///
  /// The default permits `dart:core`, `dart:async`, `dart:collection` and
  /// `dart:typed_data`. Package libraries require explicit permission. Each
  /// imported project owns the reference sources materialized by its queries.
  final ReferenceImportOptions referenceOptions;

  /// Whether [importPath] can reuse and store process-wide imported snapshots.
  ///
  /// If source files change inside the same process, call [clearCache] or create
  /// an importer with `useCache: false`.
  final bool useCache;

  /// Clears imported snapshots for every root and configuration in this process.
  ///
  /// Existing project references remain usable. Subsequent cached imports create
  /// new snapshots; this does not mutate projects already held by callers.
  static void clearCache() => HeimdallImportCache.clear();

  /// Imports every `.dart` file under [rootPath].
  ///
  /// [rootPath] is the directory to scan recursively, relative to the working
  /// directory or absolute. It defaults to `lib`. It also defines the base for
  /// each imported file's `relativePath`; the package root used for `package:`
  /// resolution is discovered separately by searching for `pubspec.yaml`.
  /// Nested packages retain their own name, language version and URI context.
  /// Directory options prune traversal before reading nested metadata or sources.
  /// On Windows, the scan directory is resolved before caching and discovery so
  /// case aliases and symbolic links use the actual directory's spelling.
  ///
  /// Returns a project containing the accepted source files, declaration objects
  /// and resolved local directive targets. Files are ordered by relative path.
  HeimdallProject importPath([String rootPath = 'lib']) {
    // Canonical scan directory and the root component of the import cache key.
    final requestedRoot = p.normalize(p.absolute(rootPath));
    // Windows directory aliases such as lib/LIB must retain the filesystem's
    // spelling in source paths, diagnostics, package context and the cache key.
    final root = Platform.isWindows ? p.normalize(Directory(requestedRoot).resolveSymbolicLinksSync()) : requestedRoot;
    if (useCache) {
      final cached = HeimdallImportCache.read(
        rootPath: root,
        importOptions: importOptions,
        referenceOptions: referenceOptions,
      );
      if (cached != null) {
        return cached;
      }
    }

    // Package name, package boundary and syntax version for this source tree.
    final context = ImportPackageContext.resolve(root);
    // Stateless parser; project/file instances own the resulting source data.
    const parser = HeimdallSourceFileParser();
    // Accepted file snapshots, sorted for deterministic rule evaluation.
    final sourceFiles =
        SourceFileDiscovery(importOptions)
            .discover(root, context)
            .map(
              (source) => parser.parse(
                root,
                source.file,
                featureSet: source.context.featureSet,
                package: source.context.package,
              ),
            )
            .toList()
          ..sort((a, b) => a.relativePath.compareTo(b.relativePath));

    // Owns the file snapshots, canonical declaration objects and query indexes.
    final project = HeimdallProject(
      rootPath: root,
      packageRootPath: context.packageRootPath,
      packageName: context.packageName,
      files: sourceFiles,
      referenceOptions: referenceOptions,
    );

    if (useCache) {
      HeimdallImportCache.write(
        rootPath: root,
        importOptions: importOptions,
        referenceOptions: referenceOptions,
        project: project,
      );
    }
    return project;
  }
}
