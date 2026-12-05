import 'package:collection/collection.dart';
import 'package:heimdall_test/src/core.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;

/// A path to a non-imported target exposed through imported local barrels.
@internal
final class LayerExportPath {
  LayerExportPath._(this.targetPath, this.targetUris);

  /// Absolute lexical path of the non-imported destination.
  final String targetPath;

  /// Original URI branches from the source import to the final export.
  final List<String> targetUris;
}

// Reading a name and writing its setter occupy distinct namespace entries.
typedef _ExportName = (String, bool);

/// A finite set of public names, or the complement of a finite excluded set.
@immutable
final class _ExportVisibility {
  const _ExportVisibility.all() : _open = true, _names = const {};
  const _ExportVisibility.empty() : _open = false, _names = const {};
  const _ExportVisibility._(this._open, this._names);

  final bool _open;
  final Set<_ExportName> _names;

  bool get isEmpty => !_open && _names.isEmpty;

  _ExportVisibility without(Set<_ExportName> names) {
    if (names.isEmpty || isEmpty) {
      return this;
    }
    return _ExportVisibility._(_open, _open ? _names.union(names) : _names.difference(names));
  }

  _ExportVisibility restrict(Iterable<Combinator> combinators) {
    var result = this;
    for (final combinator in combinators) {
      final names = {
        for (final identifier in combinator is ShowCombinator ? combinator.shownNames : (combinator as HideCombinator).hiddenNames)
          if (!identifier.name.startsWith('_')) ...[(identifier.name, false), (identifier.name, true)],
      };
      if (combinator is ShowCombinator) {
        result = _ExportVisibility._(false, result._open ? names.difference(result._names) : result._names.intersection(names));
      } else {
        result = result.without(names);
      }
      if (result.isEmpty) {
        break;
      }
    }
    return result;
  }

  _ExportVisibility union(_ExportVisibility other) {
    if (_open && other._open) {
      return _ExportVisibility._(true, _names.intersection(other._names));
    }
    if (_open) {
      return _ExportVisibility._(true, _names.difference(other._names));
    }
    if (other._open) {
      return _ExportVisibility._(true, other._names.difference(_names));
    }
    return _ExportVisibility._(false, _names.union(other._names));
  }

  _ExportVisibility difference(_ExportVisibility other) {
    if (_open && other._open) {
      return _ExportVisibility._(false, other._names.difference(_names));
    }
    if (_open) {
      return _ExportVisibility._(true, _names.union(other._names));
    }
    if (other._open) {
      return _ExportVisibility._(false, _names.intersection(other._names));
    }
    return _ExportVisibility._(false, _names.difference(other._names));
  }

  @override
  bool operator ==(Object other) =>
      other is _ExportVisibility && _open == other._open && const SetEquality<_ExportName>().equals(_names, other._names);

  @override
  int get hashCode => Object.hash(_open, const SetEquality<_ExportName>().hash(_names));
}

/// Stores a diagnostic route without copying every ancestor at each edge.
final class _ExportRoute {
  const _ExportRoute(this.uri, this.parent);

  final String uri;
  final _ExportRoute? parent;

  List<String> toUris() {
    final reversed = <String>[];
    for (_ExportRoute? route = this; route != null; route = route.parent) {
      reversed.add(route.uri);
    }
    return List.unmodifiable(reversed.reversed);
  }
}

typedef _ExportEdge = ({String uri, String path, HeimdallSourceFile? file, List<Combinator> combinators});
typedef _ExportVisit = ({String path, HeimdallSourceFile? file, _ExportVisibility visibility, _ExportRoute? route});

/// Traverses only exports of already imported files, without target I/O.
@internal
final class LayerExportPathIndex {
  /// Retains structural results only within one rule check and project snapshot.
  /// Each check creates its own index; layer builders never share these maps.
  LayerExportPathIndex(this._project);

  final HeimdallProject _project;
  final _exports = <(HeimdallSourceFile, _ExportVisibility), List<LayerExportPath>>{};
  final _edges = <HeimdallSourceFile, List<_ExportEdge>>{};
  final _shadows = <HeimdallSourceFile, Set<_ExportName>>{};

  /// Applies import filters before traversing and emits each final target once.
  Iterable<LayerExportPath> throughImport(HeimdallSourceFile barrel, ImportDirective directive, String uri) sync* {
    final visibility = const _ExportVisibility.all().restrict(directive.combinators);
    if (visibility.isEmpty || barrel.exportDirectives.isEmpty) {
      return;
    }
    final paths = _exports.putIfAbsent((barrel, visibility), () => _collect(barrel, visibility));
    for (final path in paths) {
      yield LayerExportPath._(path.targetPath, List.unmodifiable([uri, ...path.targetUris]));
    }
  }

  List<LayerExportPath> _collect(HeimdallSourceFile barrel, _ExportVisibility initial) {
    final visibleAt = <HeimdallSourceFile, _ExportVisibility>{};
    final targets = <String>{};
    final paths = <LayerExportPath>[];
    final pending = <_ExportVisit>[
      (path: barrel.absolutePath, file: barrel, visibility: initial, route: null),
    ];
    while (pending.isNotEmpty) {
      final visit = pending.removeLast();
      final file = visit.file;
      if (file == null) {
        if (targets.add(visit.path)) {
          paths.add(LayerExportPath._(visit.path, visit.route!.toUris()));
        }
        continue;
      }
      final edges = _edgesOf(file);
      if (edges.isEmpty) {
        continue;
      }

      final incoming = visit.visibility.without(_shadowedNames(file));
      final previous = visibleAt[file] ?? const _ExportVisibility.empty();
      final fresh = incoming.difference(previous);
      if (fresh.isEmpty) {
        continue;
      }
      // Propagate only newly exposed names. Set union preserves alternative
      // routes; keeping each delta's own route avoids inventing a diagnostic
      // chain from incompatible branches. Cycles add no new names and stop.
      visibleAt[file] = previous.union(fresh);
      for (final edge in edges.reversed) {
        final visibility = fresh.restrict(edge.combinators);
        if (!visibility.isEmpty) {
          pending.add((
            path: edge.path,
            file: edge.file,
            visibility: visibility,
            route: _ExportRoute(edge.uri, visit.route),
          ));
        }
      }
    }
    return paths;
  }

  List<_ExportEdge> _edgesOf(HeimdallSourceFile file) => _edges.putIfAbsent(file, () {
    final resolver = DependencyResolver(_project.filesByPath, _project.packageOf(file));
    return [
      for (final directive in file.exportDirectives)
        for (final uri in directive.targetUris)
          if (resolver.resolveLocalUri(file, uri) case final path?)
            if (p.isWithin(_project.rootPath, path)) (uri: uri, path: path, file: _project.filesByPath[path], combinators: directive.combinators),
    ];
  });

  Set<_ExportName> _shadowedNames(HeimdallSourceFile file) => _shadows.putIfAbsent(file, () {
    return {
      for (final libraryFile in _project.libraryScopes.scopeOf(file).files)
        for (final symbol in _project.declarationNamespace.declaredSymbols(libraryFile))
          if (!symbol.name.startsWith('_') && !symbol.name.startsWith('<')) ...[
            (symbol.name, symbol.kind == DeclarationSymbolKind.setter),
            if (_hasVariableSetter(symbol)) (symbol.name, true),
          ],
    };
  });

  bool _hasVariableSetter(DeclarationSymbol symbol) {
    if (symbol.kind != DeclarationSymbolKind.variable) {
      return false;
    }
    final node = symbol.declaration.node as TopLevelVariableDeclaration;
    if (!node.variables.isFinal && !node.variables.isConst) {
      return true;
    }
    // A late final variable without an initializer has a write-once setter.
    return node.variables.lateKeyword != null &&
        node.variables.isFinal &&
        node.variables.variables.any((variable) => variable.name.lexeme == symbol.name && variable.initializer == null);
  }
}
