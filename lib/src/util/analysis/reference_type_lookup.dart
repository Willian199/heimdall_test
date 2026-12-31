import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';

/// A type declaration together with the namespace that owns its syntax.
///
/// A null `library` identifies a declaration in the imported project. Otherwise
/// the node belongs to that consultation library and is never a rule subject.
@internal
@immutable
final class ReferenceTypeDeclaration {
  /// Keeps source identity independent of a particular parse or library handle.
  const ReferenceTypeDeclaration({required this.declaration, this.library, this.sourcePath, this.model})
    : assert(library == null || sourcePath != null, 'Consultation declarations require a physical source path.');

  /// Declaration syntax, used only as input to type queries.
  final CompilationUnitMember declaration;

  /// Canonical declaration model when loaded through the project registry.
  final HeimdallDeclaration? model;

  /// Reuses the model's generic binders when canonical ownership is available.
  List<TypeParameter> get declaredTypeParameters => model?.declaredTypeParameters ?? declaration.declaredTypeParameters;

  /// Reuses written parent syntax without retaining resolved hierarchy results.
  List<NamedType> get declaredParentTypes => model?.declaredParentTypes ?? declaration.declaredParentTypes;

  /// Reuses the canonical member lookup order when a model is available.
  List<NamedType> get memberLookupParentTypes => model?.memberLookupParentTypes ?? declaration.memberLookupParentTypes;

  /// Declared instance names, with syntax-only support for standalone nodes.
  Set<String> get instanceMemberNames => model?.instanceMemberNames ?? declaration.instanceMemberNames;

  /// Written methods and accessors from the canonical syntax collection.
  List<MethodDeclaration> get methods => model?.methods ?? declaration.methods;

  /// Written field statements from the canonical syntax collection.
  List<FieldDeclaration> get fields => model?.fields ?? declaration.fields;

  /// Individual field variables from the canonical syntax collection.
  List<VariableDeclaration> get fieldVariables => model?.fieldVariables ?? declaration.fieldVariables;

  /// Explicit constructors from the canonical syntax collection.
  List<ConstructorDeclaration> get constructors => model?.constructors ?? declaration.constructors;

  /// Consultation namespace, or null for imported project declarations.
  final ReferenceLibrary? library;

  /// Physical source path, distinguishing a library's parts.
  final String? sourcePath;

  @override
  bool operator ==(Object other) =>
      other is ReferenceTypeDeclaration &&
      library == other.library &&
      (library == null
          ? identical(declaration, other.declaration)
          : sourcePath == other.sourcePath &&
                declaration.name == other.declaration.name &&
                declaration.offset == other.declaration.offset &&
                declaration.runtimeType == other.declaration.runtimeType);

  @override
  int get hashCode => library == null
      ? identityHashCode(declaration)
      : Object.hash(library, sourcePath, declaration.name, declaration.offset, declaration.runtimeType);
}

/// Looks up a name through project namespaces and allowlisted reference sources.
///
/// Conditional branches retain their declaration identities. Each lookup walks
/// source namespaces with a visited set confined to the current name lookup.
@internal
final class ReferenceTypeLookup {
  /// Creates source-based visibility queries over the permitted libraries.
  /// Each query computes its answer without retaining resolution results.
  ReferenceTypeLookup(HeimdallProject project) : _project = project;

  final HeimdallProject _project;

  // Absence is conclusive only for a finite, fully loaded set of inputs.
  // Never infer visibility from this list or load an unrelated library.
  bool _noTypedefNamed(String name) {
    final options = _project.referenceOptions;
    if (options.packages.isNotEmpty || _project.typeAliases.any((alias) => alias.name == name)) {
      return false;
    }
    final registry = _project.referenceSources;
    bool excludesName(String uri) {
      if (!registry.isLoaded(uri)) {
        return false;
      }
      final sources = registry.sources(uri);
      final declarations = sources.firstOrNull?.libraryTypeModelsNamed(name);
      return declarations == null || declarations.every((model) => model.node is! TypeAlias);
    }

    return options.sdkLibraries.every(excludesName) && options.packageLibraries.every(excludesName);
  }

  /// Returns all visible type candidates named [name] at [origin].
  ///
  /// [origin] must be a top-level analyzer declaration in this project. [name]
  /// is the unqualified identifier; [prefix] is the import prefix, or null for
  /// an unprefixed reference. Local types and values shadow unprefixed imports.
  /// Imports respect `show`/`hide`, reexports, parts and conditional URI branches.
  ///
  /// Results are computed afresh and unmodifiable. Homonyms from separate libraries
  /// remain separate candidates. With [aliasesOnly], only an unambiguous
  /// typedef is returned, after accounting for all competing declarations.
  List<ReferenceTypeDeclaration> visible(CompilationUnitMember origin, String name, {String? prefix, bool aliasesOnly = false}) {
    final scope = _project.unitOf(origin);
    if (aliasesOnly && _noTypedefNamed(name)) {
      return const [];
    }
    final candidates = _visibleInScope(scope, name, prefix);
    // Ambiguity must be checked before restricting a result to typedefs.
    return aliasesOnly && candidates.singleOrNull?.declaration is! TypeAlias ? const [] : candidates;
  }

  /// Keep the branch and declaration together so diagnostics and type
  /// comparisons can use the same lookup. Only one conditional import may
  /// supply distinct declarations for a name.
  Iterable<(Directive, String, ReferenceTypeDeclaration)> dependencyRoutes(
    HeimdallSourceFile scope,
    String name, {
    String? prefix,
    bool aliasesOnly = false,
  }) sync* {
    if (aliasesOnly && _noTypedefNamed(name)) {
      return;
    }
    if (prefix == null && scope.libraryNames.contains(name)) {
      final local = scope.libraryTypeModelsNamed(name)?.singleOrNull;
      if (local != null && local.unit != scope && (!aliasesOnly || local.node is TypeAlias)) {
        for (final part in scope.libraryDependencies.whereType<PartDirective>()) {
          for (final branch in _project.resolveDirective(part).resolvedTargets) {
            if (branch.file == local.unit) {
              yield (part, branch.uri, ReferenceTypeDeclaration(declaration: local.node, model: local));
            }
          }
        }
      }
      return;
    }
    final routes = <(ImportDirective, String, ReferenceTypeDeclaration)>{};
    for (final directive in scope.libraryDependencies.whereType<ImportDirective>()) {
      if (directive.prefix?.name != prefix || !_ReferenceNamespaceSyntax._allows(directive.combinators, name)) {
        continue;
      }
      final source = const DependencyProcessor().sourceOfDirective(_project, directive);
      for (final uri in directive.targetUris) {
        final branch = _importedTypes(source, name, branch: uri);
        if (branch.isEmpty) {
          continue;
        }
        if (branch.length > 1) {
          return;
        }
        routes.add((directive, uri, branch.single));
      }
    }
    if (routes.length > 1 && routes.any((route) => route.$1 != routes.first.$1) && routes.any((route) => route.$3 != routes.first.$3)) {
      return;
    }
    for (final route in routes) {
      if (!aliasesOnly || route.$3.declaration is TypeAlias) {
        yield route;
      }
    }
  }

  /// Extensions visible at the call site, including named reexports of SDK libraries.
  Iterable<ReferenceTypeDeclaration> extensionsFor(CompilationUnitMember caller, String member) sync* {
    final scope = _project.unitOf(caller);
    final reader = _project.referenceLibrariesFor(scope);
    bool provides(HeimdallDeclaration model) =>
        model.node is ExtensionDeclaration && model.methods.any((method) => !method.isStatic && !method.isSetter && method.name.lexeme == member);

    for (final file in scope.libraryUnits) {
      for (final model in file.members.where(provides)) {
        yield ReferenceTypeDeclaration(declaration: model.node, model: model);
      }
    }

    final imports = scope.libraryDependencies.whereType<ImportDirective>();
    for (final directive in imports) {
      for (final branch in _project.resolveDirective(directive).resolvedTargets) {
        for (final symbol in _project.declarationNamespace.visibleSymbols(directive, branch.file)) {
          final model = symbol.declaration;
          if (provides(model) && !scope.libraryNames.contains(model.name)) {
            yield ReferenceTypeDeclaration(declaration: model.node, model: model);
          }
        }
      }
      for (final library in reader.libraries(directive.targetUris)) {
        yield* _exportedExtensions(library, provides, {}, directive.combinators);
      }
    }

    if (!imports.any((directive) => directive.targetUris.contains('dart:core'))) {
      final core = reader.library('dart:core');
      if (core != null) {
        yield* _exportedExtensions(core, provides, {}, const []);
      }
    }
  }

  Iterable<ReferenceTypeDeclaration> _exportedExtensions(
    ReferenceLibrary library,
    bool Function(HeimdallDeclaration) provides,
    Set<ReferenceLibrary> active,
    Iterable<Combinator> filters,
  ) sync* {
    if (!active.add(library)) {
      return;
    }
    try {
      for (final file in library.sourceFiles) {
        for (final model in file.members.where(provides)) {
          if (model.isPublic && _ReferenceNamespaceSyntax._allows(filters, model.name)) {
            yield ReferenceTypeDeclaration(declaration: model.node, model: model, library: library, sourcePath: file.absolutePath);
          }
        }
        for (final export in file.exportDirectives) {
          for (final uri in export.targetUris) {
            final next = library.importer.library(Uri.parse(library.uri).resolve(uri).toString());
            if (next != null) {
              yield* _exportedExtensions(next, provides, active, [...filters, ...export.combinators]);
            }
          }
        }
      }
    } finally {
      active.remove(library);
    }
  }

  List<ReferenceTypeDeclaration> _visibleInScope(
    HeimdallSourceFile scope,
    String name,
    String? prefix,
  ) {
    if (prefix == null) {
      final local = scope.libraryTypeModelsNamed(name);

      if (local != null) {
        return List.unmodifiable([
          for (final declaration in local) ReferenceTypeDeclaration(declaration: declaration.node, model: declaration),
        ]);
      }

      if (scope.libraryNames.contains(name)) {
        return const [];
      }
    }

    final imports = scope.libraryDependencies.whereType<ImportDirective>();
    final imported = _importedTypes(scope, name, prefix: prefix);

    if (imported.isNotEmpty || prefix != null) {
      return List.unmodifiable(imported);
    }

    return List.unmodifiable({
      for (final library in _configuredSdkLibraries(imports, _project.referenceLibrariesFor(scope))) ..._exportedTypes(library, name),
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
    final scope = _project.unitOf(origin);

    if (prefix == null && scope.libraryNames.contains(name)) {
      return false;
    }

    if (_visibleInScope(scope, name, prefix).isNotEmpty) {
      return false;
    }

    final references = _project.referenceLibrariesFor(scope);
    final library = references.library(libraryUri);

    if (library == null || library.units.isEmpty) {
      return false;
    }

    final imports = scope.libraryDependencies.whereType<ImportDirective>();

    for (final directive in imports.where(
      (directive) => directive.prefix?.name == prefix && _ReferenceNamespaceSyntax._allows(directive.combinators, name),
    )) {
      final resolution = _project.resolveDirective(directive);

      for (final uri in directive.targetUris) {
        final files = _targetsOf(resolution, uri);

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
    final sources = origin.sourceFiles;

    if (prefix == null && (_declaredTypes(origin, name).isNotEmpty || _declaresValue(sources, name))) {
      return false;
    }

    if (inLibrary(origin, name, prefix: prefix).isNotEmpty) {
      return false;
    }

    final library = origin.importer.library(libraryUri);

    if (library == null || library.units.isEmpty) {
      return false;
    }

    if (prefix == null && origin == library) {
      return true;
    }

    final imports = sources.expand((source) => source.importDirectives);

    for (final directive in imports.where(
      (directive) => directive.prefix?.name == prefix && _ReferenceNamespaceSyntax._allows(directive.combinators, name),
    )) {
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

    final sources = source is ReferenceLibrary ? source.sourceFiles : const <HeimdallSourceFile>[];

    if (source is ReferenceLibrary && (_declaredTypes(source, name).isNotEmpty || _declaresValue(sources, name, includeSetters: false))) {
      return false;
    }

    if (source is HeimdallSourceFile) {
      final scope = source;

      if (scope.hasLibraryType(name) || _declaresExportedValue(scope, name)) {
        return false;
      }
    }

    final directives = switch (source) {
      HeimdallSourceFile() => source.exportDirectives,
      ReferenceLibrary() => sources.expand((source) => source.exportDirectives),
      _ => const <ExportDirective>[],
    };

    for (final directive in directives.where((directive) => _ReferenceNamespaceSyntax._allows(directive.combinators, name))) {
      final resolution = source is HeimdallSourceFile ? _project.resolveDirective(directive) : null;

      for (final uri in directive.targetUris) {
        if (resolution != null && _targetsOf(resolution, uri).any((file) => _exportsIntrinsic(file, name, library, visiting))) {
          return true;
        }

        final resolved = source is ReferenceLibrary ? Uri.parse(source.uri).resolve(uri).toString() : uri;
        final reader = source is ReferenceLibrary ? source.importer : _project.referenceLibrariesFor(source as HeimdallSourceFile);
        final reference = reader.library(resolved);

        if (reference != null && _exportsIntrinsic(reference, name, library, visiting)) {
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
  /// Returns a fresh, unmodifiable list, empty for unresolved names. These
  /// declarations remain consultation data and never become validation subjects.
  List<ReferenceTypeDeclaration> inLibrary(ReferenceLibrary library, String name, {String? prefix}) {
    final sources = library.sourceFiles;

    if (prefix == null) {
      // Private declarations are visible inside their own library and parts.
      // Only imported/exported namespaces apply the public-name restriction.
      final own = _declaredTypes(library, name);

      if (own.isNotEmpty) {
        return own;
      }

      if (_declaresValue(sources, name)) {
        return const [];
      }
    }

    final imports = sources.expand((source) => source.importDirectives);
    final matchingImports = imports.where((directive) => directive.prefix?.name == prefix);
    final imported = {
      for (final target in _referenceLibrariesThrough(library, matchingImports, name)) ..._exportedTypes(target, name),
    };

    if (imported.isNotEmpty || prefix != null) {
      return List.unmodifiable(imported);
    }

    return List.unmodifiable({for (final reference in _configuredSdkLibraries(imports, library.importer)) ..._exportedTypes(reference, name)});
  }

  Iterable<ReferenceLibrary> _configuredSdkLibraries(Iterable<ImportDirective> imports, ReferenceSourceReader references) {
    final explicit = imports.expand((directive) => directive.targetUris).toSet();
    return references.libraries(_project.referenceOptions.sdkLibraries.where((uri) => !explicit.contains(uri)));
  }

  List<ReferenceTypeDeclaration> _exportedTypes(ReferenceLibrary library, String name) {
    if (name.startsWith('_')) {
      return const [];
    }

    return _collect(library, name, {});
  }

  List<ReferenceTypeDeclaration> _collect(ReferenceLibrary source, String name, Set<Object> visiting) {
    if (!visiting.add(source)) {
      return const [];
    }
    final sources = source.sourceFiles;
    final own = _declaredTypes(source, name);
    if (own.isNotEmpty || _declaresValue(sources, name, includeSetters: false)) {
      return own;
    }
    final exports = sources.expand((source) => source.exportDirectives);
    return [
      for (final library in _referenceLibrariesThrough(source, exports, name)) ..._collect(library, name, visiting),
    ];
  }

  // Reuse the source file's declaration collections. A setter does not shadow
  // a reexported type in the getter namespace.
  bool _declaresExportedValue(HeimdallSourceFile scope, String name) {
    if (!scope.libraryValueNames.contains(name)) {
      return false;
    }

    return _declaresValue(scope.libraryUnits, name, includeSetters: false);
  }

  List<ReferenceTypeDeclaration> _declaredTypes(ReferenceLibrary library, String name) {
    final sources = library.sourceFiles;

    if (sources.isEmpty || !sources.first.libraryTypeNames.contains(name)) {
      return const [];
    }

    return List.unmodifiable([
      for (final source in sources)
        for (final declaration in source.declaredTypesByName[name] ?? const <HeimdallDeclaration>[])
          if (!declaration.isExtension)
            ReferenceTypeDeclaration(
              declaration: declaration.node,
              library: library,
              sourcePath: source.absolutePath,
              model: declaration,
            ),
    ]);
  }

  // A local setter shadows imports, but its exported setter entry does not
  // replace a reexported type in the getter namespace.
  bool _declaresValue(
    Iterable<HeimdallSourceFile> sources,
    String name, {
    bool includeSetters = true,
  }) {
    return sources.any((source) {
      if (!source.topLevelValueNames.contains(name)) {
        return false;
      }

      if (includeSetters) {
        return true;
      }

      final hasGetter = source.topLevelFunctions.any((function) => !function.isSetter && function.name.lexeme == name);

      if (hasGetter) {
        return true;
      }

      return source.topLevelVariables.any((declaration) {
        return declaration.variables.variables.any((variable) => variable.name.lexeme == name);
      });
    });
  }

  // When local exports stay inside the snapshot, every exported match must
  // be one of its declarations. Count declarations, including homonyms and
  // parts, without treating any of them as visible until reached by a route.
  int? _localDeclarationCount(String name) {
    bool external(ExportDirective directive) => directive.matchingUris(_project.referenceOptions.allows).isNotEmpty;
    if (_project.dartExports.any(external) || _project.packageExports.any(external)) {
      return null;
    }
    var count = 0;
    for (final declaration in _project.typeDeclarations) {
      if (declaration.name == name) {
        count++;
      }
    }
    for (final alias in _project.typeAliases) {
      if (alias.name == name) {
        count++;
      }
    }
    return count;
  }

  // A dependency query selects one branch for diagnostics. Ordinary type
  // lookups walk the union of all matching imports with one cycle guard.
  Set<ReferenceTypeDeclaration> _importedTypes(HeimdallSourceFile scope, String name, {String? branch, String? prefix}) {
    final found = <ReferenceTypeDeclaration>{};
    if (name.startsWith('_')) {
      return found;
    }
    final visited = <Object>{};
    late final limit = _localDeclarationCount(name);
    var localCount = 0;

    void visit(HeimdallSourceFile source, String uri) {
      final path = const DependencyProcessor().resolveLocalUri(source, uri);
      final file = path == null ? null : _project.unitAtPath(path);
      if (file == null) {
        final library = _project.referenceSources.library(uri);
        if (library != null) {
          found.addAll(_collect(library, name, visited));
        }
        return;
      }
      if (!visited.add(file)) {
        return;
      }
      final own = file.libraryTypeModelsNamed(name);
      if (own != null) {
        for (final model in own) {
          if (found.add(ReferenceTypeDeclaration(declaration: model.node, model: model))) {
            localCount++;
          }
        }
        return;
      }
      if (file.exportDirectives.isEmpty || _declaresExportedValue(file, name) || localCount == limit) {
        return;
      }
      for (final export in file.exportDirectives) {
        if (!_ReferenceNamespaceSyntax._allows(export.combinators, name)) {
          continue;
        }
        for (final uri in export.targetUris) {
          visit(file, uri);
        }
        if (localCount == limit) {
          return;
        }
      }
    }

    if (branch != null) {
      visit(scope, branch);
    } else {
      for (final directive in scope.libraryDependencies.whereType<ImportDirective>()) {
        if (directive.prefix?.name != prefix || !_ReferenceNamespaceSyntax._allows(directive.combinators, name)) {
          continue;
        }
        final source = const DependencyProcessor().sourceOfDirective(_project, directive);
        for (final uri in directive.targetUris) {
          visit(source, uri);
        }
      }
    }
    return found;
  }

  Iterable<HeimdallSourceFile> _targetsOf(DirectiveResolution resolution, String uri) {
    return resolution.resolvedTargets.where((target) => target.uri == uri).map((target) => target.file);
  }

  Iterable<ReferenceLibrary> _referenceLibrariesThrough(
    ReferenceLibrary source,
    Iterable<NamespaceDirective> directives,
    String name,
  ) {
    final base = Uri.parse(source.uri);
    final uris = directives
        .where((directive) => _ReferenceNamespaceSyntax._allows(directive.combinators, name))
        .expand((directive) => directive.targetUris)
        .map((uri) => base.resolve(uri).toString());

    // Use only immediate imports or exports registered by the importer.
    // The reader applies the allowlist independently to every URI.
    return source.importer.libraries(uris);
  }
}

/// Stateless source operations; no computed result is retained.
abstract final class _ReferenceNamespaceSyntax {
  static bool _allows(Iterable<Combinator> combinators, String name) => combinators.every(
    (combinator) => switch (combinator) {
      ShowCombinator() => combinator.shownNames.any((identifier) => identifier.name == name),
      HideCombinator() => !combinator.hiddenNames.any((identifier) => identifier.name == name),
    },
  );
}
