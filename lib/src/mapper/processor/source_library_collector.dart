import 'package:heimdall_test/heimdall_test.dart';

/// Immutable local library ownership shared by the source model's projections.
typedef SourceLibraryMetadata = ({List<HeimdallSourceFile> units, List<Directive> directives});

/// Derives local library associations without evaluating declaration members.
final class SourceLibraryCollector {
  /// Creates a stateless source association collector.
  const SourceLibraryCollector();

  /// Resolves the source's written parts against the imported source selection.
  List<HeimdallSourceFile> collectParts(HeimdallSourceFile source, HeimdallProject project) {
    const dependencies = DependencyProcessor();
    final parts = <HeimdallSourceFile>{};

    for (final directive in source.partDirectives) {
      final path = dependencies.resolveLocalUri(source, directive.uri.stringValue);
      final part = path == null ? null : project.unitAtPath(path);
      if (part != null) {
        parts.add(part);
      }
    }

    return List.unmodifiable(parts);
  }

  /// Groups the canonical part associations once for all local libraries.
  Map<HeimdallSourceFile, List<HeimdallSourceFile>> collectOwners(List<HeimdallSourceFile> files) {
    final owners = <HeimdallSourceFile, List<HeimdallSourceFile>>{};
    for (final owner in files) {
      for (final part in owner.partUnits) {
        (owners[part] ??= []).add(owner);
      }
    }
    return Map.unmodifiable({for (final entry in owners.entries) entry.key: List<HeimdallSourceFile>.unmodifiable(entry.value)});
  }

  /// Collects library units and written dependencies in one lazy operation.
  SourceLibraryMetadata collectLibrary(HeimdallSourceFile source, HeimdallProject project) {
    final units = <HeimdallSourceFile>{source};
    final directives = _importAndPartDirectives(source).toList();
    final isPart = source.partOfDirectives.isNotEmpty;

    if (isPart) {
      for (final owner in project.partOwners[source] ?? const <HeimdallSourceFile>[]) {
        units
          ..add(owner)
          ..addAll(owner.partUnits);
        directives.addAll(_importAndPartDirectives(owner));
      }
    } else {
      units.addAll(source.partUnits);
    }

    return (units: List.unmodifiable(units), directives: List.unmodifiable(directives));
  }

  Iterable<Directive> _importAndPartDirectives(HeimdallSourceFile source) sync* {
    yield* source.importDirectives;
    yield* source.partDirectives;
  }
}
