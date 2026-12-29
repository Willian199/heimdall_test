import 'package:heimdall_test/heimdall_test.dart';

/// Materializes only the exact inputs bound by HeimdallFileImporter.importPath.
final class ReferenceSourceLoader {
  /// Uses only project-owned metadata and source identities.
  const ReferenceSourceLoader();

  /// Loads each allowed URI once, including unavailable libraries.
  void loadAll(ReferenceSourceRegistry registry, Iterable<String> uris) {
    for (final uri in uris) {
      if (registry.isLoaded(uri) || !registry.project.referenceOptions.allows(uri)) {
        continue;
      }
      registry.registerSources(uri, _loadLibrary(registry, uri));
    }
  }

  List<HeimdallSourceFile> _loadLibrary(ReferenceSourceRegistry registry, String uri) {
    final inputs = registry.inputsFor(uri);
    if (inputs.isEmpty) {
      return const [];
    }

    final path = inputs.first.path;
    final previous = registry.sourcesAtPath(path);
    if (previous != null) {
      return previous;
    }

    final models = List<HeimdallSourceFile>.unmodifiable([
      for (final input in inputs) registry.file(input.path, input.load),
    ]);
    for (final source in models) {
      source.attachReferenceLibrary(models);
    }
    registry.registerPath(path, models);
    return models;
  }
}
