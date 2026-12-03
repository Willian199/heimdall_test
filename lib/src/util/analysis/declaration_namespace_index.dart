import 'package:analyzer/dart/element/element.dart';
import 'package:collection/collection.dart';
import 'package:heimdall_test/src/core.dart';

/// Internal association between a visible name and its original declaration.
final class DeclarationSymbol {
  const DeclarationSymbol._(this.declaration, this.name, this.kind, this.element);

  /// Imported declaration, retaining its original node and source file.
  final HeimdallDeclaration declaration;

  /// Individual name used by import and export combinators.
  final String name;

  /// Whether this symbol denotes a type, function, accessor, or variable.
  final DeclarationSymbolKind kind;

  /// Semantic element when the caller supplied a resolved AST.
  final Element? element;

  bool get _isPublic => !name.startsWith('_') && !name.startsWith('<');
}

/// Resolves project-scoped import/export namespaces for rule queries.
///
/// This resolves individual names, getter/setter visibility, parts, reexports
/// and combinators. It does not decide whether a declaration uses a symbol;
/// reference queries reuse these namespaces to build dependency edges.
///
/// Acyclic subgraphs are reused across traversals. Inside export cycles only
/// completed root results are cached, preserving path-dependent shadowing.
final class DeclarationNamespaceIndex {
  /// Creates lazy namespaces for one imported [project] snapshot.
  DeclarationNamespaceIndex(HeimdallProject project) : _project = project;

  final HeimdallProject _project;

  final _declared = <HeimdallSourceFile, List<DeclarationSymbol>>{};
  final _exported = <HeimdallSourceFile, List<DeclarationSymbol>>{};
  final _visible = <(Directive, HeimdallSourceFile), List<DeclarationSymbol>>{};
  final _acyclicExports = <HeimdallSourceFile, List<DeclarationSymbol>>{};
  final _exportedTypes = <HeimdallSourceFile, List<CompilationUnitMember>>{};
  final _visibleTypes = <(Directive, HeimdallSourceFile), List<CompilationUnitMember>>{};
  final _typesThrough = <Directive, List<CompilationUnitMember>>{};

  late final Map<HeimdallSourceFile, List<HeimdallSourceFile>> _exportGraph = {
    for (final file in _project.files) file: [for (final directive in file.exportDirectives) ..._project.dependencyOf(directive).targetFiles],
  };

  late final Set<HeimdallSourceFile> _cyclicFiles = {
    for (final component in stronglyConnectedComponents(_exportGraph))
      if (component.length > 1 || _exportGraph[component.single]!.contains(component.single)) ...component,
  };

  /// All names declared in a file, including private symbols in `part` files.
  /// [file] must be imported into this project. Each top-level variable has its
  /// own symbol, even when several variables share one declaration node. Returns
  /// a cached, unmodifiable list with semantic elements when the AST is resolved.
  List<DeclarationSymbol> declaredSymbols(HeimdallSourceFile file) => _declared.putIfAbsent(file, () {
    _project.packageOf(file);
    return List.unmodifiable([
      for (final declaration in [...file.typeDeclarations, ...file.typeAliases])
        DeclarationSymbol._(_project.declarationOf(declaration), declaration.name, DeclarationSymbolKind.type, declaration.declaredFragment?.element),
      for (final declaration in file.topLevelFunctions)
        DeclarationSymbol._(
          _project.declarationOf(declaration),
          declaration.name.lexeme,
          declaration.isSetter
              ? DeclarationSymbolKind.setter
              : declaration.isGetter
              ? DeclarationSymbolKind.getter
              : DeclarationSymbolKind.function,
          declaration.declaredFragment?.element,
        ),
      for (final declaration in file.topLevelVariables)
        for (final variable in declaration.variables.variables)
          DeclarationSymbol._(
            _project.declarationOf(declaration),
            variable.name.lexeme,
            DeclarationSymbolKind.variable,
            variable.declaredFragment?.element,
          ),
    ]);
  });

  /// Public symbols reachable through the library's parts and reexports.
  /// [file] supplies the namespace root. Traversal respects `show`/`hide` and
  /// local shadowing, terminates export cycles and returns an unmodifiable list.
  List<DeclarationSymbol> exportedSymbols(HeimdallSourceFile file) => _exported.putIfAbsent(file, () => _collect(file, {}));

  List<DeclarationSymbol> _collect(HeimdallSourceFile file, Set<HeimdallSourceFile> visiting) {
    if (visiting.contains(file)) {
      return const [];
    }
    if (_cyclicFiles.contains(file)) {
      return _collectUncached(file, visiting);
    }
    return _acyclicExports.putIfAbsent(file, () => _collectUncached(file, visiting));
  }

  List<DeclarationSymbol> _collectUncached(HeimdallSourceFile file, Set<HeimdallSourceFile> visiting) {
    final nextVisiting = {...visiting, file};
    final local = {
      ...declaredSymbols(file).where((symbol) => symbol._isPublic),
      for (final part in file.partDirectives)
        for (final target in _project.dependencyOf(part).targetFiles) ...declaredSymbols(target).where((symbol) => symbol._isPublic),
    };
    // Getters and setters have separate namespace entries. A variable declares
    // a getter and, when mutable, a setter as well.
    final localNames = {
      for (final symbol in local) ...[
        (symbol.name, symbol.kind == DeclarationSymbolKind.setter),
        if (symbol.kind == DeclarationSymbolKind.variable &&
            symbol.declaration.node is TopLevelVariableDeclaration &&
            !(symbol.declaration.node as TopLevelVariableDeclaration).variables.isFinal &&
            !(symbol.declaration.node as TopLevelVariableDeclaration).variables.isConst)
          (symbol.name, true),
      ],
    };
    return List.unmodifiable({
      ...local,
      for (final export in file.exportDirectives)
        for (final target in _project.dependencyOf(export).targetFiles)
          ..._applyCombinators(
            _collect(target, nextVisiting),
            export.combinators,
          ).where((symbol) => !localNames.contains((symbol.name, symbol.kind == DeclarationSymbolKind.setter))),
    });
  }

  /// Names visible through a specific conditional branch of a directive.
  /// [directive] supplies import/export combinators; [target] is the imported
  /// file for that URI branch. Part directives expose private symbols too.
  /// Results are cached per directive and target and cannot be modified.
  List<DeclarationSymbol> visibleSymbols(Directive directive, HeimdallSourceFile target) => _visible.putIfAbsent((directive, target), () {
    _project.dependencyOf(directive);
    if (directive is PartDirective) {
      return declaredSymbols(target);
    }
    final symbols = exportedSymbols(target);
    return switch (directive) {
      ImportDirective(:final combinators) || ExportDirective(:final combinators) => _applyCombinators(symbols, combinators),
      _ => symbols,
    };
  });

  /// Cached type projection of a library's exported namespace.
  List<CompilationUnitMember> exportedTypes(HeimdallSourceFile file) => _exportedTypes.putIfAbsent(file, () => _typeNodes(exportedSymbols(file)));

  /// Cached type projection for one local directive branch.
  List<CompilationUnitMember> visibleTypes(Directive directive, HeimdallSourceFile target) =>
      _visibleTypes.putIfAbsent((directive, target), () => _typeNodes(visibleSymbols(directive, target)));

  /// Combines conditional branches while retaining each declaration once.
  List<CompilationUnitMember> typesThrough(Directive directive) => _typesThrough.putIfAbsent(directive, () {
    return List.unmodifiable({
      for (final target in _project.dependencyOf(directive).targetFiles) ...visibleTypes(directive, target),
    });
  });

  List<CompilationUnitMember> _typeNodes(List<DeclarationSymbol> symbols) => List.unmodifiable([
    for (final symbol in symbols)
      if (symbol.kind == DeclarationSymbolKind.type) symbol.declaration.node,
  ]);

  List<DeclarationSymbol> _applyCombinators(List<DeclarationSymbol> symbols, NodeList<Combinator> combinators) {
    if (combinators.isEmpty) {
      return symbols;
    }
    Iterable<DeclarationSymbol> visible = symbols;
    for (final combinator in combinators) {
      if (combinator is ShowCombinator) {
        final names = combinator.shownNames.map((name) => name.name).toSet();
        visible = visible.where((symbol) => names.contains(symbol.name));
      } else if (combinator is HideCombinator) {
        final names = combinator.hiddenNames.map((name) => name.name).toSet();
        visible = visible.where((symbol) => !names.contains(symbol.name));
      }
    }
    return List.unmodifiable(visible);
  }
}
