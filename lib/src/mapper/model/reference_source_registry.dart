import 'dart:collection';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;

/// A file bound to its importer at discovery time. Callers supply no path.
@internal
typedef ReferenceInput = ({String path, HeimdallSourceFile Function() load});

/// Project-owned source inputs and their canonical package/library/file identity.
/// The importer seals the available inputs before publishing the snapshot.
@internal
final class ReferenceSourceRegistry {
  /// Registers imported input identities; external source state starts empty.
  ReferenceSourceRegistry(this.project) {
    for (final source in project.files) {
      _localSourcesByPath[source.absolutePath] = source;
      _sourcesBySyntax[source.unit] = source;
    }
  }

  /// Snapshot owning every model registered here.
  final HeimdallProject project;

  final _libraries = <String, ReferenceLibrary>{};
  final _sourcesByUri = <String, List<HeimdallSourceFile>>{};
  final _sourcesByPath = <String, List<HeimdallSourceFile>>{};
  final _files = <String, HeimdallSourceFile>{};
  final _localSourcesByPath = HashMap<String, HeimdallSourceFile>(equals: p.equals, hashCode: p.hash);
  final _sourcesBySyntax = HashMap<CompilationUnit, HeimdallSourceFile>.identity();
  final _packages = <String, HeimdallPackage>{};
  Map<String, List<ReferenceInput>>? _inputs;
  Error? _sdkError;

  /// Read-only dependency identities declared by the importer.
  Map<String, HeimdallPackage> get packages => UnmodifiableMapView(_packages);

  /// Bind exact library and part paths once, including an empty selection.
  void declareInputs(Map<String, HeimdallPackage> packages, Map<String, List<ReferenceInput>> inputs, {Error? sdkError}) {
    if (_inputs != null) {
      throw StateError('Reference inputs are already declared.');
    }
    _packages.addAll(packages);
    _inputs = Map.unmodifiable({for (final entry in inputs.entries) entry.key: List<ReferenceInput>.unmodifiable(entry.value)});
    _sdkError = sdkError;
  }

  /// A lookup cannot discover a file or extend an existing library.
  List<ReferenceInput> inputsFor(String uri) {
    if (!project.referenceOptions.allows(uri)) {
      return const [];
    }
    if (_sdkError != null && uri.startsWith('dart:')) {
      throw _sdkError!;
    }
    return _inputs?[uri] ?? const [];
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

  /// Models already materialized under the imported library path.
  List<HeimdallSourceFile>? sourcesAtPath(String path) => _sourcesByPath[path];

  /// Selects an imported input using the platform's path identity semantics.
  HeimdallSourceFile? localSourceAtPath(String path) => _localSourcesByPath[path];

  /// Whether the platform considers distinct imported paths equivalent.
  bool get hasLocalPathCollisions => _localSourcesByPath.length != project.validationFiles.length;

  /// Preserves one physical file/source model independently of import routes.
  HeimdallSourceFile file(String path, HeimdallSourceFile Function() create) => _files.putIfAbsent(path, () {
    final source = create();
    _sourcesBySyntax[source.unit] = source;
    return source;
  });

  /// Records canonical library membership declared during import.
  void registerPath(String path, List<HeimdallSourceFile> sources) => _sourcesByPath[path] = sources;

  /// Publishes a completed library, including aliases of previously loaded paths.
  void registerSources(String uri, List<HeimdallSourceFile> sources) {
    _sourcesByUri[uri] = sources;
    sources.firstOrNull?.package.addReferenceLibrary(library(uri)!);
  }

  /// Finds ownership by AST identity without reading sources or resolving names.
  HeimdallSourceFile? sourceOf(AstNode node) => _sourcesBySyntax[node.root];
}
