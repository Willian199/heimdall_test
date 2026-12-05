import 'dart:collection';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';

/// A type declaration together with the namespace that owns its syntax.
///
/// A null `library` identifies a declaration in the imported project. Otherwise
/// the node belongs to that consultation library and is never a rule subject.
@internal
typedef ReferenceTypeDeclaration = ({CompilationUnitMember declaration, ReferenceLibrary? library});

/// Looks up a name through project namespaces and allowlisted reference sources.
///
/// Conditional branches retain their declaration identities. Export namespaces
/// are cached only after propagation through the graph has stabilized.
@internal
final class ReferenceTypeLookup {
  /// Creates lazy visibility queries over [project] and its reference allowlist.
  /// All materialized lookup results remain scoped to this project snapshot.
  ReferenceTypeLookup(HeimdallProject project) : _project = project;

  final HeimdallProject _project;
  final _visible = <(HeimdallSourceFile, String?, String), List<ReferenceTypeDeclaration>>{};
  final _namespaces = <ReferenceLibrary, Map<String, List<ReferenceTypeDeclaration>>>{};
  final _referenceVisible = <(ReferenceLibrary, String?, String), List<ReferenceTypeDeclaration>>{};
  // A name only selects candidates inside one library. Each candidate retains
  // its AST identity and library; homonyms from other libraries stay distinct.
  final _libraryTypes = <ReferenceLibrary, Map<String, List<ReferenceTypeDeclaration>>>{};
  final _libraryValues = <(ReferenceLibrary, bool), Set<String>>{};

  /// Returns all visible type candidates named [name] at [origin].
  ///
  /// [origin] must be a top-level analyzer declaration in this project. [name]
  /// is the unqualified identifier; [prefix] is the import prefix, or null for
  /// an unprefixed reference. Local types and values shadow unprefixed imports.
  /// Imports respect `show`/`hide`, reexports, parts and conditional URI branches.
  ///
  /// Results are cached and unmodifiable. Homonyms from separate libraries
  /// remain separate candidates rather than being selected by name alone.
  List<ReferenceTypeDeclaration> visible(CompilationUnitMember origin, String name, {String? prefix}) {
    final file = _project.declarationOf(origin).file;
    return _visible.putIfAbsent((file, prefix, name), () {
      final scope = _project.libraryScopes.scopeOf(file);
      if (prefix == null) {
        final local = scope.typesByName[name];
        if (local != null) {
          return List.unmodifiable([for (final declaration in local) (declaration: declaration, library: null)]);
        }
        if (scope.names.contains(name)) {
          return const [];
        }
      }
      final imports = scope.dependencies.whereType<ImportDirective>();
      final imported = {
        for (final directive in imports)
          if (directive.prefix?.name == prefix && _allows(directive.combinators, name)) ..._through(directive, name, {}),
      };
      if (imported.isNotEmpty || prefix != null) {
        return List.unmodifiable(imported);
      }
      return List.unmodifiable({
        for (final library in _configuredSdkLibraries(imports, _project.referenceLibrariesFor(file))) ..._exportedTypes(library, name),
      });
    });
  }

  /// Checks a compiler-provided name whose library has no source declaration.
  ///
  /// [origin] supplies the imported scope; [name] is the unqualified compiler
  /// name and [libraryUri] identifies its defining SDK library. [prefix] selects
  /// an explicit import prefix, or null for unprefixed lookup. Returns false if
  /// a local/imported declaration hides the name or the library is not allowed.
  /// Export paths still respect combinators and reference-library permissions.
  bool isIntrinsicVisible(CompilationUnitMember origin, String name, String libraryUri, {String? prefix}) {
    final file = _project.declarationOf(origin).file;
    final scope = _project.libraryScopes.scopeOf(file);
    if (prefix == null && scope.names.contains(name) || visible(origin, name, prefix: prefix).isNotEmpty) {
      return false;
    }
    final references = _project.referenceLibrariesFor(file);
    final library = references.library(libraryUri);
    if (library == null || library.units.isEmpty) {
      return false;
    }
    final imports = scope.dependencies.whereType<ImportDirective>();
    for (final directive in imports.where((directive) => directive.prefix?.name == prefix && _allows(directive.combinators, name))) {
      for (final uri in directive.targetUris) {
        final files = _targetsOf(directive, uri);
        if (files.any((file) => _exportsIntrinsic(file, name, library, {}))) {
          return true;
        }
        final reference = references.library(uri);
        if (reference != null && _exportsIntrinsic(reference, name, library, {})) {
          return true;
        }
      }
    }
    return prefix == null && _configuredSdkLibraries(imports, references).contains(library);
  }

  /// Checks a compiler-provided name in a consultation library's own namespace.
  /// The same allowlist, shadows and export combinators apply as in [inLibrary].
  bool isIntrinsicVisibleInLibrary(ReferenceLibrary origin, String name, String libraryUri, {String? prefix}) {
    if (prefix == null && (_declaredTypes(origin, name).isNotEmpty || _declaresValue(origin, name)) ||
        inLibrary(origin, name, prefix: prefix).isNotEmpty) {
      return false;
    }
    final library = origin.importer.library(libraryUri);
    if (library == null || library.units.isEmpty) {
      return false;
    }
    if (prefix == null && origin == library) {
      return true;
    }
    final imports = origin.units.expand((unit) => unit.directives).whereType<ImportDirective>();
    for (final directive in imports.where((directive) => directive.prefix?.name == prefix && _allows(directive.combinators, name))) {
      for (final uri in directive.targetUris) {
        final reference = origin.importer.library(Uri.parse(origin.uri).resolve(uri).toString());
        if (reference != null && _exportsIntrinsic(reference, name, library, {})) {
          return true;
        }
      }
    }
    return prefix == null && _configuredSdkLibraries(imports, origin.importer).contains(library);
  }

  bool _exportsIntrinsic(Object source, String name, ReferenceLibrary library, Set<Object> visiting) {
    if (!visiting.add(source)) {
      return false;
    }
    if (source == library) {
      return true;
    }
    if (source is ReferenceLibrary && (_declaredTypes(source, name).isNotEmpty || _declaresValue(source, name, includeSetters: false))) {
      return false;
    }
    if (source is HeimdallSourceFile &&
        _project.libraryScopes
            .scopeOf(source)
            .files
            .expand(_project.declarationNamespace.declaredSymbols)
            .any((symbol) => symbol.name == name && symbol.kind != DeclarationSymbolKind.setter)) {
      return false;
    }
    final directives = switch (source) {
      HeimdallSourceFile() => source.exportDirectives,
      ReferenceLibrary() => source.units.expand((unit) => unit.directives).whereType<ExportDirective>(),
      _ => const <ExportDirective>[],
    };
    for (final directive in directives.where((directive) => _allows(directive.combinators, name))) {
      for (final uri in directive.targetUris) {
        if (source is HeimdallSourceFile && _targetsOf(directive, uri).any((file) => _exportsIntrinsic(file, name, library, {...visiting}))) {
          return true;
        }
        final resolved = source is ReferenceLibrary ? Uri.parse(source.uri).resolve(uri).toString() : uri;
        final reader = source is ReferenceLibrary ? source.importer : _project.referenceLibrariesFor(source as HeimdallSourceFile);
        final reference = reader.library(resolved);
        if (reference != null && _exportsIntrinsic(reference, name, library, {...visiting})) {
          return true;
        }
      }
    }
    return false;
  }

  /// Resolves names in a consultation AST without attaching validation context.
  ///
  /// [library] is an allowed consultation handle from this project. [name] is
  /// an unqualified identifier; [prefix] selects an import prefix or null for
  /// unprefixed lookup. Each transitive import/export URI must also be allowed.
  /// Returns a cached, unmodifiable list, empty for unresolved names. These
  /// declarations remain consultation data and never become validation subjects.
  List<ReferenceTypeDeclaration> inLibrary(ReferenceLibrary library, String name, {String? prefix}) =>
      _referenceVisible.putIfAbsent((library, prefix, name), () => _inLibrary(library, name, prefix: prefix));

  List<ReferenceTypeDeclaration> _inLibrary(ReferenceLibrary library, String name, {String? prefix}) {
    if (prefix == null) {
      // Private declarations are visible inside their own library and parts.
      // Only imported/exported namespaces apply the public-name restriction.
      final own = _declaredTypes(library, name);
      if (own.isNotEmpty) {
        return own;
      }
      if (_declaresValue(library, name)) {
        return const [];
      }
    }
    final imports = library.units.expand((unit) => unit.directives).whereType<ImportDirective>();
    final imported = {
      for (final directive in imports)
        if (directive.prefix?.name == prefix && _allows(directive.combinators, name))
          for (final uri in directive.targetUris) ..._referenceUri(uri, library, name),
    };
    if (imported.isNotEmpty || prefix != null) {
      return List.unmodifiable(imported);
    }
    return List.unmodifiable({for (final reference in _configuredSdkLibraries(imports, library.importer)) ..._exportedTypes(reference, name)});
  }

  Iterable<ReferenceLibrary> _configuredSdkLibraries(Iterable<ImportDirective> imports, ReferenceLibraryImporter references) {
    final explicit = imports.expand((directive) => directive.targetUris).toSet();
    return _project.referenceOptions.sdkLibraries.where((uri) => !explicit.contains(uri)).map(references.library).whereType<ReferenceLibrary>();
  }

  List<ReferenceTypeDeclaration> _exportedTypes(ReferenceLibrary library, String name) {
    return name.startsWith('_') ? const [] : _exportNamespace(library)[name] ?? const [];
  }

  Map<String, List<ReferenceTypeDeclaration>> _exportNamespace(ReferenceLibrary root) {
    if (_namespaces[root] case final cached?) {
      return cached;
    }
    final namespaces = <ReferenceLibrary, Map<String, Set<ReferenceTypeDeclaration>>>{};
    final localNames = <ReferenceLibrary, Set<String>>{};
    final dependents = <ReferenceLibrary, List<({ReferenceLibrary library, ExportDirective directive})>>{};
    final pending = ListQueue<ReferenceLibrary>()..add(root);
    while (pending.isNotEmpty) {
      final library = pending.removeFirst();
      if (namespaces.containsKey(library)) {
        continue;
      }
      if (_namespaces[library] case final cached?) {
        namespaces[library] = {for (final entry in cached.entries) entry.key: entry.value.toSet()};
        continue;
      }
      final own = _libraryTypes.putIfAbsent(library, () => _indexLibraryTypes(library));
      localNames[library] = {...own.keys, ..._valueNames(library, includeSetters: false)};
      namespaces[library] = {
        for (final entry in own.entries)
          if (!entry.key.startsWith('_')) entry.key: entry.value.toSet(),
      };
      for (final directive in library.units.expand((unit) => unit.directives).whereType<ExportDirective>()) {
        for (final uri in directive.targetUris) {
          final target = library.importer.library(Uri.parse(library.uri).resolve(uri).toString());
          if (target != null) {
            (dependents[target] ??= []).add((library: library, directive: directive));
            pending.add(target);
          }
        }
      }
    }

    // Propagate complete candidate sets until no export can add a declaration.
    // Local declarations and edge combinators remain barriers on every pass.
    final changed = ListQueue<ReferenceLibrary>()..addAll(namespaces.keys);
    final queued = namespaces.keys.toSet();
    while (changed.isNotEmpty) {
      final target = changed.removeFirst();
      queued.remove(target);
      for (final edge in dependents[target] ?? const <({ReferenceLibrary library, ExportDirective directive})>[]) {
        var added = false;
        for (final entry in namespaces[target]!.entries) {
          if (localNames[edge.library]!.contains(entry.key) || !_allows(edge.directive.combinators, entry.key)) {
            continue;
          }
          final candidates = namespaces[edge.library]!.putIfAbsent(entry.key, () => {});
          final previous = candidates.length;
          candidates.addAll(entry.value);
          added |= candidates.length != previous;
        }
        if (added && queued.add(edge.library)) {
          changed.add(edge.library);
        }
      }
    }
    for (final entry in namespaces.entries) {
      _namespaces.putIfAbsent(
        entry.key,
        () => Map.unmodifiable({
          for (final symbol in entry.value.entries) symbol.key: List<ReferenceTypeDeclaration>.unmodifiable(symbol.value),
        }),
      );
    }
    return _namespaces[root]!;
  }

  List<ReferenceTypeDeclaration> _collect(Object source, String name, Set<Object> visiting) {
    if (name.startsWith('_') || visiting.contains(source)) {
      return const [];
    }
    final next = {...visiting, source};
    if (source is HeimdallSourceFile) {
      final symbols = [
        ..._project.declarationNamespace.declaredSymbols(source),
        for (final part in source.partDirectives)
          for (final file in _project.dependencyOf(part).targetFiles) ..._project.declarationNamespace.declaredSymbols(file),
      ].where((symbol) => symbol.name == name);
      if (symbols.isNotEmpty) {
        return [
          for (final symbol in symbols)
            if (symbol.kind == DeclarationSymbolKind.type) (declaration: symbol.declaration.node, library: null),
        ];
      }
      return [
        for (final directive in source.exportDirectives)
          if (_allows(directive.combinators, name)) ..._through(directive, name, next),
      ];
    }
    if (source is ReferenceLibrary) {
      return _exportedTypes(source, name);
    }
    return const [];
  }

  Map<String, List<ReferenceTypeDeclaration>> _indexLibraryTypes(ReferenceLibrary library) {
    final types = <String, List<ReferenceTypeDeclaration>>{};
    for (final unit in library.units) {
      for (final declaration in unit.declarations) {
        final name = _name(declaration);
        if (name != null) {
          (types[name] ??= []).add((declaration: declaration, library: library));
        }
      }
    }
    return Map.unmodifiable({for (final entry in types.entries) entry.key: List<ReferenceTypeDeclaration>.unmodifiable(entry.value)});
  }

  List<ReferenceTypeDeclaration> _declaredTypes(ReferenceLibrary library, String name) =>
      _libraryTypes.putIfAbsent(library, () => _indexLibraryTypes(library))[name] ?? const [];

  // A local setter shadows imports, but its exported setter entry does not
  // replace a reexported type in the getter namespace.
  bool _declaresValue(ReferenceLibrary library, String name, {bool includeSetters = true}) =>
      _valueNames(library, includeSetters: includeSetters).contains(name);

  Set<String> _valueNames(ReferenceLibrary library, {bool includeSetters = true}) => _libraryValues.putIfAbsent(
    (library, includeSetters),
    () => Set.unmodifiable({
      for (final unit in library.units)
        for (final declaration in unit.declarations)
          if (declaration is FunctionDeclaration && (includeSetters || !declaration.isSetter))
            declaration.name.lexeme
          else if (declaration is TopLevelVariableDeclaration)
            for (final variable in declaration.variables.variables) variable.name.lexeme,
    }),
  );

  Iterable<ReferenceTypeDeclaration> _through(UriBasedDirective directive, String name, Set<Object> visiting) sync* {
    for (final uri in directive.targetUris) {
      final files = _targetsOf(directive, uri);
      if (files.isNotEmpty) {
        for (final file in files) {
          yield* _collect(file, name, visiting);
        }
      } else {
        final library = _project.referenceLibrariesFor(_project.dependencyOf(directive).file).library(uri);
        if (library != null) {
          yield* _exportedTypes(library, name);
        }
      }
    }
  }

  Iterable<HeimdallSourceFile> _targetsOf(UriBasedDirective directive, String uri) =>
      _project.dependencyOf(directive).resolvedTargets.where((target) => target.uri == uri).map((target) => target.file);

  Iterable<ReferenceTypeDeclaration> _referenceUri(String uri, ReferenceLibrary source, String name) {
    final resolved = Uri.parse(source.uri).resolve(uri).toString();
    final library = source.importer.library(resolved);
    return library == null ? const [] : _exportedTypes(library, name);
  }
}

String? _name(CompilationUnitMember declaration) => switch (declaration) {
  ClassDeclaration() => declaration.namePart.typeName.lexeme,
  TypeAlias() => declaration.name.lexeme,
  EnumDeclaration() => declaration.namePart.typeName.lexeme,
  MixinDeclaration() => declaration.name.lexeme,
  ExtensionTypeDeclaration() => declaration.extensionTypePrimaryConstructor.typeName.lexeme,
  _ => null,
};

bool _allows(Iterable<Combinator> combinators, String name) => combinators.every(
  (combinator) => switch (combinator) {
    ShowCombinator() => combinator.shownNames.any((identifier) => identifier.name == name),
    HideCombinator() => !combinator.hiddenNames.any((identifier) => identifier.name == name),
  },
);
