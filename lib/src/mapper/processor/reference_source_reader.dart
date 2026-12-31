import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/mapper/processor/reference_source_loader.dart';
import 'package:meta/meta.dart';

/// Projection of a canonical consultation source and its physical identity.
typedef ReferenceSource = ({String path, CompilationUnit unit});

/// Reads external sources through one project-owned package/library registry.
/// Standalone readers create their own isolated snapshot on first use.
final class ReferenceSourceReader {
  /// Uses the package configuration of the subject's owning package.
  /// With an existing [project], both allowlists must permit each requested URI.
  ReferenceSourceReader(this.packageRoot, this.options, {HeimdallProject? project}) : _project = project;

  HeimdallProject? _project;

  /// Snapshot holding all sources loaded by this reader.
  HeimdallProject get project => _project ??= _createProject();

  HeimdallProject _createProject() => HeimdallFileImporter(
    referenceOptions: options,
    importOptions: const [_ReferencesOnly()],
    useCache: false,
  ).importPath(packageRoot);

  /// Source package root used to find the nearest package configuration.
  final String packageRoot;

  /// Immutable consultation permissions and SDK selection.
  final ReferenceImportOptions options;

  /// Only packages declared by the owning import are visible.
  Map<String, HeimdallPackage> get packages => project.referenceSources.packages;

  /// Canonical models, materialized once through the loader when first needed.
  List<HeimdallSourceFile> sourceFiles(String uri) {
    if (library(uri) == null) {
      return const [];
    }

    final registry = project.referenceSources;

    if (!registry.isLoaded(uri)) {
      const ReferenceSourceLoader().loadAll(registry, [uri]);
    }

    return registry.sources(uri);
  }

  /// Returns a permitted library's existing ASTs, loading it on first use.
  List<ReferenceSource> readSources(String uri) => library(uri)?.readSources() ?? const [];

  /// A read-only projection of ASTs owned by the project's source models.
  List<CompilationUnit> unitsFor(String uri) => List.unmodifiable(sourceFiles(uri).map((source) => source.unit));

  /// Returns the project's canonical handle without parsing the library.
  ReferenceLibrary? library(String uri) {
    // Check standalone requests before the project getter can trigger an import.
    if (!identical(options, _project?.referenceOptions) && !options.allows(uri)) {
      return null;
    }

    return project.referenceSources.library(uri);
  }

  /// Reads a requested group once, using the same declared sources.
  Iterable<ReferenceLibrary> libraries(Iterable<String> uris) {
    final permitted = uris.map(library).nonNulls.toList();
    if (permitted.isNotEmpty) {
      const ReferenceSourceLoader().loadAll(project.referenceSources, permitted.map((entry) => entry.uri));
    }

    return List.unmodifiable(permitted);
  }

  /// Queries allowed SDK classes and their supported parent syntax.
  @visibleForTesting
  bool hasSdkInstanceMember(String type, String member) {
    return _hasSdkInstanceMember(type, member, {});
  }

  bool _hasSdkInstanceMember(String type, String member, Set<String> active) {
    if (!active.add(type)) {
      return false;
    }

    try {
      for (final uri in options.sdkLibraries) {
        final model = library(uri)?.classModelNamed(type);

        if (model == null) {
          continue;
        }

        if (model.instanceMemberNames.contains(member)) {
          return true;
        }

        for (final parent in model.memberLookupParentTypes) {
          if (_hasSdkInstanceMember(parent.name.lexeme, member, active)) {
            return true;
          }
        }

        return type != 'Object' && _hasSdkInstanceMember('Object', member, active);
      }

      return false;
    } finally {
      active.remove(type);
    }
  }
}

/// Import metadata and references without scanning local files.
final class _ReferencesOnly implements DirectoryImportOption {
  const _ReferencesOnly();

  @override
  String get cacheKey => 'references-only';

  @override
  bool includesDirectory(String absolutePath) => false;

  @override
  bool includes(String absolutePath) => false;
}
