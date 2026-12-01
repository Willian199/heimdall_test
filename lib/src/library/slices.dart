import 'dart:collection';

import 'package:heimdall_test/src/core.dart';
import 'package:heimdall_test/src/util/analysis/declaration_dependency_queries.dart';

/// Builder for slice-based dependency rules.
///
/// Paths are relative to the imported root. With the default `lib/` import,
/// `features/(*)` groups `lib/features/login/...` into the `login` slice and
/// `lib/features/account/...` into `account`. Files outside the pattern do not
/// become slices; dependencies within the same slice are ignored.
///
/// Direct imports, exports and parts create edges to matching target files,
/// including unused direct imports. Used types and top-level values also create
/// edges through barrel imports to their declaring slices. An unused declaration
/// merely reexported by an imported barrel does not create that additional edge.
/// `part of` identifies ownership and does not create a reverse edge.
///
/// Each rule checks the project once, so its report's `checkedCount` is one,
/// rather than the number of slices. No matching slices produces an empty graph
/// and no findings; `allowEmpty()` does not validate whether the pattern matched.
final class HeimdallSlices {
  /// Creates a slice builder using [pattern].
  ///
  /// The first `(*)` captures the slice name. If the pattern has no `(*)`, each
  /// matching file's full relative path is its own slice identifier.
  ///
  /// `*` matches within one segment; `**` can match across directories. `(*)`
  /// both matches and captures a nonempty segment. A trailing capture is a slice
  /// root, so `features/(*)` includes files at every depth within each feature.
  /// With a suffix, the whole pattern must match: `features/(*)/domain/*.dart`
  /// selects files directly in `domain/`, whereas
  /// `features/(*)/domain/**/*.dart` also includes nested files.
  const HeimdallSlices.matching(String pattern) : _pattern = pattern;

  final String _pattern;

  /// Builds a rule that reports dependency cycles between slices.
  ///
  /// A one-way dependency such as `login -> account` passes. A path returning to
  /// its source, such as `login -> account -> login`, produces a finding containing
  /// those slice names. Findings describe the cycle without an import location.
  /// At most 100 cycles are reported; this is not an enumeration of every possible
  /// cycle in the graph. To reject one-way edges too, use
  /// [shouldNotDependOnEachOther].
  ///
  /// ```dart
  /// Heimdall.slices('features/(*)')
  ///     .shouldBeFreeOfCycles()
  ///     .check(project)
  ///     .assertNoFindings();
  /// ```
  HeimdallRule<HeimdallProject> shouldBeFreeOfCycles() {
    return HeimdallRule(
      descriptionPrefix: 'Heimdall slices matching $_pattern',
      selector: (project) => [project],
      predicate: const HeimdallPredicate('imported project', _allProjects),
      condition: HeimdallCondition('be free of cycles', (item, project) {
        final cycles = _findCycles(_buildGraph(project));
        final findings = cycles
            .map(
              (cycle) => HeimdallValidationInfo(
                message: 'Cycle detected: ${cycle.join(' -> ')}',
              ),
            )
            .toList();
        return HeimdallFindings(
          subject: item,
          passed: findings.isEmpty,
          findings: findings,
        );
      }),
    );
  }

  /// Rejects dependencies between different slices, except shared destinations.
  ///
  /// [sharedSlices] contains captured slice names, such as `shared`, rather than
  /// source paths. A target in that list is permitted: `login -> shared` passes.
  /// The exception applies only to destinations; `shared -> login` is still
  /// rejected. Internal dependencies such as `login -> login` always pass.
  ///
  /// Each distinct forbidden source/target pair produces one finding, even when
  /// several files introduce that edge. Findings name the two slices without
  /// an import location. This method rejects even acyclic cross-slice access.
  ///
  /// ```dart
  /// Heimdall.slices('features/(*)')
  ///     .shouldNotDependOnEachOther(sharedSlices: ['shared'])
  ///     .check(project)
  ///     .assertNoFindings();
  /// ```
  HeimdallRule<HeimdallProject> shouldNotDependOnEachOther({
    Iterable<String> sharedSlices = const [],
  }) {
    final sharedSliceSet = sharedSlices.map(normalizePath).toSet();
    return HeimdallRule(
      descriptionPrefix: 'Heimdall slices matching $_pattern',
      selector: (project) => [project],
      predicate: const HeimdallPredicate('imported project', _allProjects),
      condition: HeimdallCondition('not depend on each other', (item, project) {
        final graph = _buildGraph(project, sharedSliceSet: sharedSliceSet);
        final findings = [
          for (final entry in graph.entries)
            for (final target in entry.value) HeimdallValidationInfo(message: 'Slice ${entry.key} depends on $target'),
        ];
        return HeimdallFindings(
          subject: item,
          passed: findings.isEmpty,
          findings: findings,
        );
      }),
    );
  }

  Map<String, Set<String>> _buildGraph(
    HeimdallProject project, {
    Set<String> sharedSliceSet = const {},
  }) {
    final graph = <String, Set<String>>{};
    final declarationsByFile = <HeimdallSourceFile, List<HeimdallDeclaration>>{};
    for (final declaration in project.declarations) {
      (declarationsByFile[declaration.file] ??= []).add(declaration);
    }
    for (final file in project.files) {
      final sourceSlice = _sliceId(file.relativePath);
      if (sourceSlice == null) {
        continue;
      }
      graph.putIfAbsent(sourceSlice, LinkedHashSet.new);
      final targetPaths = <String>{};
      for (final dependency in file.resolvedDependencies(project)) {
        // A part-of directive describes ownership, not a reverse dependency.
        if (dependency is PartOfDirective) {
          continue;
        }
        for (final targetFile in project.dependencyOf(dependency).targetFiles) {
          targetPaths.add(targetFile.relativePath);
          // Imports expose a namespace; only references create dependencies on
          // declarations behind that namespace. Exports still expose their API
          // even when this file contains no declarations that use it.
          if (dependency is! ImportDirective) {
            targetPaths.addAll(
              project.declarationNamespace.visibleSymbols(dependency, targetFile).map((symbol) => symbol.declaration.relativePath),
            );
          }
        }
      }
      for (final declaration in declarationsByFile[file] ?? const <HeimdallDeclaration>[]) {
        targetPaths.addAll(
          allDeclarationDependenciesFrom(declaration, project).map((dependency) => dependency.target.relativePath),
        );
      }
      for (final targetPath in targetPaths) {
        final targetSlice = _sliceId(targetPath);
        if (targetSlice != null && targetSlice != sourceSlice && !sharedSliceSet.contains(normalizePath(targetSlice))) {
          graph[sourceSlice]!.add(targetSlice);
        }
      }
    }
    return graph;
  }

  String? _sliceId(String relativePath) {
    final normalizedPattern = normalizePath(_pattern);
    final normalizedPath = normalizePath(relativePath);
    if (!normalizedPattern.contains('(*)')) {
      return pathMatches(normalizedPath, normalizedPattern) ? normalizedPath : null;
    }
    return captureSlicePathSegment(normalizedPath, normalizedPattern);
  }
}

bool _allProjects(HeimdallProject _, HeimdallProject project) => true;

List<List<String>> _findCycles(Map<String, Set<String>> graph) {
  final cycles = <List<String>>[];
  final stack = <String>[];
  final visited = <String>{};

  void visit(String node) {
    if (cycles.length >= 100) {
      return;
    }
    if (stack.contains(node)) {
      cycles.add(stack.skip(stack.indexOf(node)).toList()..add(node));
      return;
    }
    if (!visited.add(node)) {
      return;
    }
    stack.add(node);
    for (final next in graph[node] ?? const <String>{}) {
      visit(next);
      if (cycles.length >= 100) {
        break;
      }
    }
    stack.removeLast();
  }

  graph.keys.forEach(visit);
  return cycles;
}
