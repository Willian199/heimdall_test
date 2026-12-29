import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/directive_resolution_extension.dart';

/// Fixed package import subsets for one selected snapshot.
typedef PackageImports = ({
  List<ImportDirective> internal,
  List<ImportDirective> external,
  List<ImportDirective> src,
});

/// Overlapping subsets of import or export nodes in source order.
typedef NamespaceDirectives<T extends NamespaceDirective> = ({
  List<T> resolved,
  List<T> unresolvedLocal,
  List<T> external,
});

/// Mutually exclusive subsets of part nodes.
typedef PartDirectives = ({
  List<PartDirective> resolved,
  List<PartDirective> unresolved,
});

/// Groups source directives without retaining any resolved targets.
final class ProjectDirectiveCollector {
  /// Creates a collector without retaining the project or any lookup results.
  const ProjectDirectiveCollector();

  /// Resolves each directive once, even if different branches qualify for all three lists.
  NamespaceDirectives<T> namespaces<T extends NamespaceDirective>(
    HeimdallProject project,
    Iterable<T> directives,
  ) {
    final resolved = <T>[];
    final unresolvedLocal = <T>[];
    final external = <T>[];

    for (final directive in directives) {
      final result = project.resolveDirective(directive);

      if (result.targetFiles.isNotEmpty) {
        resolved.add(directive);
      }

      if (result.hasExternalTarget) {
        external.add(directive);
      }

      if (result.hasUnresolvedLocalTarget) {
        unresolvedLocal.add(directive);
      }
    }

    return (
      resolved: List.unmodifiable(resolved),
      unresolvedLocal: List.unmodifiable(unresolvedLocal),
      external: List.unmodifiable(external),
    );
  }

  /// Splits part directives by local availability, including malformed paths.
  PartDirectives parts(HeimdallProject project) {
    final resolved = <PartDirective>[];
    final unresolved = <PartDirective>[];

    for (final directive in project.partDirectives) {
      final result = project.resolveDirective(directive);

      if (result.targetFiles.isEmpty) {
        unresolved.add(directive);
      } else {
        resolved.add(directive);
      }
    }

    return (
      resolved: List.unmodifiable(resolved),
      unresolved: List.unmodifiable(unresolved),
    );
  }

  /// Conditional imports can contribute to several groups, once per group.
  PackageImports packageImports(
    Iterable<HeimdallSourceFile> files,
  ) {
    final internal = <ImportDirective>{};
    final external = <ImportDirective>{};
    final src = <ImportDirective>{};

    for (final file in files) {
      for (final occurrence in file.sourceUris) {
        final directive = occurrence.directive;
        final uri = occurrence.uri;

        if (directive is! ImportDirective || uri == null) {
          continue;
        }

        if (uri.scheme != 'package' || !occurrence.isValid) {
          continue;
        }

        final segments = uri.pathSegments;

        if (segments.first == file.package.name) {
          internal.add(directive);
        } else {
          external.add(directive);
        }

        if (segments[1] == 'src') {
          src.add(directive);
        }
      }
    }

    return (
      internal: List.unmodifiable(internal),
      external: List.unmodifiable(external),
      src: List.unmodifiable(src),
    );
  }
}
