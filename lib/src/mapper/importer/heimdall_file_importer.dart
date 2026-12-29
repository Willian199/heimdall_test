import 'dart:convert';
import 'dart:io';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/mapper/importer/import_cache.dart';
import 'package:heimdall_test/src/mapper/importer/package_metadata_processor.dart';
import 'package:heimdall_test/src/mapper/importer/project_assembly.dart';
import 'package:heimdall_test/src/mapper/importer/source_file_discovery.dart';
import 'package:heimdall_test/src/mapper/importer/source_file_parser.dart';
import 'package:heimdall_test/src/mapper/processor/external_package_collector.dart';
import 'package:heimdall_test/src/util/extension/uri_extension.dart';
import 'package:package_config/package_config_types.dart';
import 'package:path/path.dart' as p;

typedef _ReferenceEntry = ({String uri, String name, String root, String path});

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
  /// Rules reuse the parsed files selected by [importOptions]. Type queries
  /// can read a reference library's parts on first use. Only paths registered
  /// during this import are available to those queries.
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

    _declareReferences(project);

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

  void _declareReferences(HeimdallProject project) {
    final options = project.referenceOptions;
    final config = options.packages.isEmpty && options.packageLibraries.isEmpty ? null : _readPackages(project.packageRootPath);
    final location = options.sdkLibraries.isEmpty ? null : _sdkLocation();
    final sdk = location?.path;
    final packages = const ExternalPackageCollector().collect(project, config, sdk);
    final inputs = <String, List<ReferenceInput>>{};
    final entries = <String, ParsedDartSource>{};

    for (final (:uri, :name, :root, :path) in [
      if (sdk != null) ..._sdkEntries(sdk),
      if (config != null) ..._packageEntries(config, packages),
    ]) {
      if (!options.allows(uri) || inputs.containsKey(uri)) {
        continue;
      }
      final package = packages[name]!;
      final entry = _referenceFile(root, path);
      if (entry == null) {
        continue;
      }
      final parsed = entries.putIfAbsent(entry.path, () => _parse(package.rootPath, entry, package));
      if (parsed.unit.directives.any((directive) => directive is PartOfDirective)) {
        continue;
      }
      final files = _libraryFiles(Directory(root).resolveSymbolicLinksSync(), entry, parsed);
      inputs[uri] = [
        for (final file in files) (path: file.path, load: () => _loadReference(project, package, file, entries[file.path])),
      ];
    }
    project.referenceSources.declareInputs(packages, inputs, sdkError: location?.error);
  }

  ({String? path, Error? error}) _sdkLocation() {
    final manifest = referenceOptions.sdkLibrariesPath;
    if (manifest != null) {
      // The directory containing the selected manifest stands in for SDK/lib.
      return (path: p.dirname(p.dirname(manifest)), error: null);
    }
    return DartSdkPathProcessor.locate(Platform.resolvedExecutable, sdkPath: referenceOptions.sdkPath);
  }

  // The SDK manifest is an import input only when SDK libraries were requested.
  Iterable<_ReferenceEntry> _sdkEntries(String sdk) sync* {
    final custom = referenceOptions.sdkLibrariesPath;
    final manifest = File(custom ?? p.join(sdk, 'lib', 'libraries.json'));
    final root = manifest.parent.path;
    if (custom == null && !manifest.existsSync()) {
      return;
    }
    final platforms = jsonDecode(manifest.readAsStringSync()) as Map<String, dynamic>;
    for (final uri in referenceOptions.sdkLibraries) {
      final name = Uri.parse(uri).path;
      for (final platform in [platforms['vm'], platforms['vm_common'], ...platforms.values]) {
        if (platform case {'libraries': final Map<String, dynamic> libraries}) {
          if (libraries[name] case {'uri': final String path}) {
            yield (uri: uri, name: uri, root: root, path: p.normalize(manifest.uri.resolve(path).toFilePath()));
            break;
          }
        }
      }
    }
  }

  Iterable<_ReferenceEntry> _packageEntries(PackageConfig config, Map<String, HeimdallPackage> packages) sync* {
    for (final dependency in config.packages) {
      final name = dependency.name;
      final package = packages[name];
      if (package == null) {
        continue;
      }
      final root = p.normalize(dependency.packageUriRoot.toFilePath());
      if (!p.equals(root, package.rootPath) && !p.isWithin(package.rootPath, root)) {
        continue;
      }
      if (!referenceOptions.packages.contains(name)) {
        for (final uri in referenceOptions.packageLibraries) {
          final parts = Uri.parse(uri).pathSegments;
          if (parts.first == name) {
            yield (uri: uri, name: name, root: root, path: p.joinAll([root, ...parts.skip(1)]));
          }
        }
        continue;
      }
      final directory = Directory(root);
      if (!directory.existsSync()) {
        continue;
      }
      for (final file in directory.listSync(recursive: true, followLinks: false).whereType<File>()) {
        if (file.path.endsWith('.dart')) {
          final relative = p.split(p.relative(file.path, from: root));
          yield (uri: Uri(scheme: 'package', pathSegments: [name, ...relative]).toString(), name: name, root: root, path: file.path);
        }
      }
    }
  }

  // Capture the paths from the original directives. Queries cannot extend this set.
  Iterable<File> _libraryFiles(String root, File entry, ParsedDartSource parsed) {
    final files = <String, File>{entry.path: entry};
    for (final directive in parsed.unit.directives.whereType<PartDirective>()) {
      final part = Uri.tryParse(directive.uri.stringValue ?? '');
      if (part == null || part.hasScheme || part.sourcePathSegments == null || !part.path.endsWith('.dart')) {
        continue;
      }
      final file = _referenceFile(root, p.normalize(entry.uri.resolveUri(part).toFilePath()));
      if (file != null) {
        files[file.path] = file;
      }
    }
    return files.values;
  }

  PackageConfig? _readPackages(String root) {
    final custom = referenceOptions.packageConfigPath;
    final config = custom == null ? _findPackageConfig(root) : File(custom);
    return config == null ? null : PackageConfig.parseBytes(config.readAsBytesSync(), config.uri);
  }

  File? _findPackageConfig(String root) {
    var directory = Directory(root);
    while (true) {
      final config = File(p.join(directory.path, '.dart_tool', 'package_config.json'));
      if (config.existsSync()) {
        return config;
      }
      if (directory.parent.path == directory.path) {
        return null;
      }
      directory = directory.parent;
    }
  }

  File? _referenceFile(String root, String path) {
    if (!p.isWithin(root, path) || !path.endsWith('.dart')) {
      return null;
    }
    final file = File(path);
    if (!file.existsSync()) {
      return null;
    }
    final resolved = file.resolveSymbolicLinksSync();
    return p.isWithin(Directory(root).resolveSymbolicLinksSync(), resolved) ? File(resolved) : null;
  }

  HeimdallSourceFile _loadReference(HeimdallProject project, HeimdallPackage package, File file, ParsedDartSource? entry) {
    if (entry == null && !p.equals(file.resolveSymbolicLinksSync(), file.path)) {
      throw StateError('Reference path changed after import: ${file.path}');
    }
    final parsed = entry ?? _parse(package.rootPath, file, package);
    final unit = ProjectAssembler.createUnit(parsed)..attachProject(project);
    package.addReferenceFile(unit.file);
    return unit;
  }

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
