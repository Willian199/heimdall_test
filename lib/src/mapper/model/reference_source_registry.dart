import 'dart:collection';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/mapper/importer/source_file_parser.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;

/// A file bound to its importer at discovery time. Callers supply no path.
@internal
typedef ReferenceInput = ({String path, ParsedDartSource Function() load});

/// Project-owned source inputs and their canonical package/library/file identity.
/// The importer fixes exact inputs and package roots before publishing the snapshot.
@internal
final class ReferenceSourceRegistry {
  /// Binds all permissions and inputs before any lookup can run.
  ReferenceSourceRegistry(
    this.project, {
    required Map<String, HeimdallPackage> packages,
    required Map<String, List<ReferenceInput>> inputs,
    List<ReferenceInput> Function(String uri)? resolvePackage,
    Error? sdkError,
  }) : packages = Map.unmodifiable(packages),
       _inputs = {for (final entry in inputs.entries) entry.key: List<ReferenceInput>.unmodifiable(entry.value)},
       _resolvePackage = resolvePackage,
       _sdkError = sdkError;

  /// Snapshot owning every model registered here.
  final HeimdallProject project;

  /// Read-only dependency identities declared by the importer.
  final Map<String, HeimdallPackage> packages;

  final Map<String, List<ReferenceInput>> _inputs;
  final List<ReferenceInput> Function(String uri)? _resolvePackage;
  final Error? _sdkError;
  final _libraries = <String, ReferenceLibrary>{};
  final _sourcesByUri = <String, List<HeimdallSourceFile>>{};
  final _sourcesByPath = HashMap<String, List<HeimdallSourceFile>>(equals: p.equals, hashCode: p.hash);
  late final HashMap<String, HeimdallSourceFile> _localSourcesByPath = _indexLocalPaths();
  late final HashMap<CompilationUnit, HeimdallSourceFile> _localSourcesBySyntax = _indexLocalSyntax();
  final _externalSourcesBySyntax = HashMap<CompilationUnit, HeimdallSourceFile>.identity();

  /// Fixes a whole-package library's inputs on first lookup, including misses.
  List<ReferenceInput> inputsFor(String uri) {
    if (!project.referenceOptions.allows(uri)) {
      return const [];
    }
    if (_sdkError != null && uri.startsWith('dart:')) {
      throw _sdkError;
    }
    final resolve = _resolvePackage;
    if (resolve == null || !uri.startsWith('package:')) {
      return _inputs[uri] ?? const [];
    }
    return _inputs.putIfAbsent(uri, () => List.unmodifiable(resolve(uri)));
  }

  /// Returns the canonical handle without reading the library.
  ReferenceLibrary? library(String uri) {
    // Registered handles were already allowed by this project's immutable options.
    final existing = _libraries[uri];
    if (existing != null) {
      return existing;
    }

    final options = project.referenceOptions;
    if (!options.allows(uri)) {
      return null;
    }

    final handle = ReferenceLibrary(uri, project.packageRootPath, options, registry: this);
    _libraries[uri] = handle;
    return handle;
  }

  /// Includes unavailable libraries whose first load completed with no sources.
  bool isLoaded(String uri) => _sourcesByUri.containsKey(uri);

  /// Models already materialized for this URI; this accessor performs no I/O.
  List<HeimdallSourceFile> sources(String uri) => _sourcesByUri[uri] ?? const [];

  /// Library that owns an already materialized entry or part.
  List<HeimdallSourceFile>? sourcesAtPath(String path) => _sourcesByPath[path];

  /// Selects an imported input using the platform's path identity semantics.
  HeimdallSourceFile? localSourceAtPath(String path) => _localSourcesByPath[path];

  /// Whether the platform considers distinct imported paths equivalent.
  bool get hasLocalPathCollisions => _localSourcesByPath.length != project.validationFiles.length;

  HashMap<String, HeimdallSourceFile> _indexLocalPaths() {
    final paths = HashMap<String, HeimdallSourceFile>(equals: p.equals, hashCode: p.hash);
    for (final file in project.validationFiles) {
      paths[file.absolutePath] = file.compilationUnit;
    }
    return paths;
  }

  /// Publishes files only after the entire library has been read and linked.
  void registerSources(String uri, List<HeimdallSourceFile> sources) {
    if (sources.isNotEmpty) {
      final entry = sources.first;
      if (!_sourcesByPath.containsKey(entry.absolutePath)) {
        for (final source in sources) {
          _sourcesByPath[source.absolutePath] = sources;
          _externalSourcesBySyntax[source.unit] = source;
          source.package.addReferenceFile(source.file);
        }
      }
      entry.package.addReferenceLibrary(library(uri)!);
    }
    _sourcesByUri[uri] = sources;
  }

  /// Finds ownership by AST identity without reading sources or resolving names.
  HeimdallSourceFile? sourceOf(AstNode node) {
    final root = node.root;
    return _externalSourcesBySyntax[root] ?? _localSourcesBySyntax[root];
  }

  HashMap<CompilationUnit, HeimdallSourceFile> _indexLocalSyntax() {
    final sources = HashMap<CompilationUnit, HeimdallSourceFile>.identity();
    for (final file in project.validationFiles) {
      final source = file.compilationUnit;
      sources[source.unit] = source;
    }
    return sources;
  }
}
