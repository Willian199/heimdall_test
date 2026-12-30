import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/mapper/importer/project_assembly.dart';
import 'package:path/path.dart' as p;

/// Materializes libraries through the project's declared inputs and package roots.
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
      return p.equals(previous.first.absolutePath, path) ? previous : const [];
    }

    final units = <HeimdallSourceFile>[];
    for (final input in inputs) {
      if (registry.sourcesAtPath(input.path) != null) {
        throw ArgumentError('Reference part already belongs to another library: ${input.path}');
      }
      units.add(ProjectAssembler.createUnit(input.load())..attachProject(registry.project));
    }
    final models = List<HeimdallSourceFile>.unmodifiable(units);
    for (final source in models) {
      source.attachReferenceLibrary(models);
    }
    return models;
  }
}
