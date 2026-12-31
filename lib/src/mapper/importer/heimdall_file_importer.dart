import 'dart:io';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/mapper/importer/import_cache.dart';
import 'package:heimdall_test/src/mapper/importer/package_metadata_processor.dart';
import 'package:heimdall_test/src/mapper/importer/project_assembly.dart';
import 'package:heimdall_test/src/mapper/importer/source_file_discovery.dart';
import 'package:heimdall_test/src/mapper/importer/source_file_parser.dart';
import 'package:path/path.dart' as p;

/// Imports a Dart source tree into Heimdall's project model.
///
/// Parsing preserves the real analyzer nodes, such as [CompilationUnitMember]
/// and [Directive]. The project associates each top-level declaration with its
/// source file so rules can read paths and locations directly from their subject.
/// Discovery selects paths, the importer captures content for the parser, and
/// the assembler connects source ownership. Declaration models, internal
/// members and local library associations are then created lazily on first use.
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
  /// Each filter in [importOptions] must accept a file before parsing.
  /// Supplying a list replaces the default generated-file exclusion.
  ///
  /// With [useCache] enabled, imports with the same normalized root, filter
  /// keys and reference settings share a project. Set it to `false` to
  /// create an independent snapshot on every call.
  ///
  /// [referenceOptions] declares which SDK/package inputs may be used later.
  /// These sources are not added to the files checked by rules.
  const HeimdallFileImporter({
    this.importOptions = const [ExcludeGeneratedDartImportOption.defaults()],
    this.useCache = true,
    this.referenceOptions = const ReferenceImportOptions.defaults(),
  });

  /// Filters that determine which discovered Dart files enter the project.
  ///
  /// All entries are combined with AND. The default excludes common generated
  /// suffixes. An empty list accepts every discovered Dart file. Package-relative
  /// options receive paths from the package root. Other options receive absolute
  /// paths. Keep the supplied configuration stable when reusing cached imports.
  final List<ImportOption> importOptions;

  /// Allowlist and SDK configuration for external type and member queries.
  ///
  /// The default permits `dart:core`, `dart:async`, `dart:collection` and
  /// `dart:typed_data`. Package libraries require explicit permission. Each
  /// library is materialized once into the owning project's source models.
  final ReferenceImportOptions referenceOptions;

  /// Whether [importPath] can reuse and store process-wide imported snapshots.
  ///
  /// If source files change inside the same process, call [clearCache] or create
  /// an importer with `useCache: false`.
  final bool useCache;

  /// Clears imported snapshots for every root and configuration in this process.
  ///
  /// Subsequent imports create new snapshots. Existing projects remain usable.
  static void clearCache() => HeimdallImportCache.clear();

  /// Imports accepted `.dart` files below [rootPath] into a source snapshot.
  ///
  /// [rootPath] is the directory to scan recursively, relative to the working
  /// directory or absolute. It defaults to `lib`. It also defines the base for
  /// each imported file's `relativePath`. The importer searches [rootPath]
  /// and its parents for the nearest `pubspec.yaml` to find the package root.
  /// Nested packages retain their own name, language version and URI context.
  /// Directory options prune traversal before reading nested metadata or sources.
  /// On Windows, the scan directory is resolved before caching and discovery so
  /// case aliases and symbolic links use the actual directory's spelling.
  ///
  /// [references] replaces [referenceOptions] for this call only, including
  /// nested packages and the cache key. To skip all external metadata and
  /// sources, use `importPath('lib', const ReferenceImportOptions.none())`.
  /// An explicit metadata file must exist when its library selection is enabled.
  ///
  /// Returns parsed source snapshots ordered by relative path, or the existing
  /// project on a matching cache hit. Syntax errors appear in the diagnostics.
  /// Filesystem and package metadata errors propagate to the caller.
  ///
  /// Rules reuse the parsed files selected by [importOptions]. SDK and exact
  /// package entries are bound during import. Whole-package selections bind
  /// each library and its parts on first use within the imported package root.
  HeimdallProject importPath([String rootPath = 'lib', ReferenceImportOptions? references]) {
    final importer = references == null ? this : HeimdallFileImporter(importOptions: importOptions, useCache: useCache, referenceOptions: references);
    return importer._importPath(rootPath);
  }

  HeimdallProject _importPath(String rootPath) {
    final root = _normalizeRoot(rootPath);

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

    final package = _primaryPackage(root);
    final sources = _parseSources(root, package);
    final project = ProjectAssembler.assembleHeimdallProject(
      rootPath: root,
      primaryPackage: package,
      sources: sources,
      referenceOptions: referenceOptions,
      importOptions: importOptions,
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

  HeimdallPackage _primaryPackage(String root) {
    var directory = Directory(root);
    while (true) {
      final manifest = File(p.join(directory.path, 'pubspec.yaml'));
      if (manifest.existsSync()) {
        return _readPackage(directory.path, manifest);
      }
      if (directory.parent.path == directory.path) {
        return _readPackage(root, null);
      }
      directory = directory.parent;
    }
  }

  HeimdallPackage _readPackage(String root, File? manifest) =>
      const PackageMetadataProcessor().resolve(root, manifest?.readAsStringSync(), referenceOptions: referenceOptions);

  String _normalizeRoot(String rootPath) {
    final absolutePath = p.normalize(p.absolute(rootPath));

    if (!Platform.isWindows) {
      return absolutePath;
    }
    // Windows case aliases and symlinks must share the actual path spelling
    // in diagnostics, discovered source paths and the project cache key.
    return p.normalize(Directory(absolutePath).resolveSymbolicLinksSync());
  }

  ParsedDartSource _parse(String root, File file, HeimdallPackage package) =>
      const HeimdallSourceFileParser().parse(root, p.normalize(file.absolute.path), file.readAsStringSync(), package: package);

  List<ParsedDartSource> _parseSources(String root, HeimdallPackage package) {
    final discovery = SourceFileDiscovery(importOptions, _readPackage);
    final sources = <ParsedDartSource>[];

    for (final source in discovery.discover(root, package)) {
      sources.add(_parse(root, source.file, source.package));
    }

    return sources;
  }
}
