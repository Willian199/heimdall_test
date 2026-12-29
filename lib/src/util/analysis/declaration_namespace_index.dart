import 'package:analyzer/dart/element/element.dart';
import 'package:heimdall_test/src/core.dart';
import 'package:heimdall_test/src/util/analysis/namespace_visibility.dart';
import 'package:meta/meta.dart';

/// Internal association between a visible name and its original declaration.
@immutable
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

  /// Whether this declaration introduces a setter in its defining library.
  /// A late final variable without an initializer has a write-once setter.
  bool get declaresSetter {
    if (kind == DeclarationSymbolKind.setter) {
      return true;
    }
    if (kind != DeclarationSymbolKind.variable) {
      return false;
    }
    final node = declaration.node as TopLevelVariableDeclaration;
    return !node.variables.isFinal && !node.variables.isConst ||
        node.variables.lateKeyword != null &&
            node.variables.isFinal &&
            node.variables.variables.any((variable) => variable.name.lexeme == name && variable.initializer == null);
  }

  bool get _isPublic => !name.startsWith('_') && !name.startsWith('<');

  @override
  bool operator ==(Object other) =>
      other is DeclarationSymbol && identical(declaration, other.declaration) && name == other.name && kind == other.kind;

  @override
  int get hashCode => Object.hash(declaration, name, kind);
}

/// Resolves project-scoped import/export namespaces for rule queries.
///
/// This resolves individual names, getter/setter visibility, parts, reexports
/// and combinators. It does not decide whether a declaration uses a symbol;
/// reference queries reuse these namespaces to build dependency edges.
///
/// Each query visits source/name/namespace states without retaining answers.
final class DeclarationNamespaceIndex {
  /// Creates namespace queries for one imported [project] snapshot.
  DeclarationNamespaceIndex(HeimdallProject project) : _project = project;

  final HeimdallProject _project;

  /// All names declared in a file, including private symbols in `part` files.
  /// [file] must be imported into this project. Each top-level variable has its
  /// own symbol, even when several variables share one declaration node. Returns
  /// a fresh, unmodifiable list with semantic elements when the AST is resolved.
  List<DeclarationSymbol> declaredSymbols(HeimdallSourceFile file) {
    _project.packageOf(file);
    final types = <DeclarationSymbol>[];
    final aliases = <DeclarationSymbol>[];
    final functions = <DeclarationSymbol>[];
    final variables = <DeclarationSymbol>[];

    // Canonical owners are already present in the source's lazy children.
    // Keep kind ordering without looking each AST node up in the whole project.
    for (final declaration in file.members) {
      final node = declaration.node;
      if (declaration.isTypeDeclaration) {
        types.add(DeclarationSymbol._(declaration, declaration.name, DeclarationSymbolKind.type, node.declaredFragment?.element));
      }
      if (node is TypeAlias) {
        aliases.add(DeclarationSymbol._(declaration, declaration.name, DeclarationSymbolKind.type, node.declaredFragment?.element));
      }
      if (node is FunctionDeclaration) {
        functions.add(
          DeclarationSymbol._(
            declaration,
            node.name.lexeme,
            node.isSetter
                ? DeclarationSymbolKind.setter
                : node.isGetter
                ? DeclarationSymbolKind.getter
                : DeclarationSymbolKind.function,
            node.declaredFragment?.element,
          ),
        );
      }
      if (node is TopLevelVariableDeclaration) {
        for (final variable in node.variables.variables) {
          variables.add(
            DeclarationSymbol._(
              declaration,
              variable.name.lexeme,
              DeclarationSymbolKind.variable,
              variable.declaredFragment?.element,
            ),
          );
        }
      }
    }

    return List.unmodifiable([...types, ...aliases, ...functions, ...variables]);
  }

  /// Public symbols reachable through the library's parts and reexports.
  /// [file] supplies the namespace root. Traversal respects `show`/`hide` and
  /// local shadowing, terminates export cycles and returns an unmodifiable list.
  /// When [name] is supplied, resolves only that namespace entry.
  List<DeclarationSymbol> exportedSymbols(HeimdallSourceFile file, {String? name}) {
    _project.packageOf(file);
    return _collect(
      file,
      name == null ? const NamespaceVisibility(true, {}) : NamespaceVisibility(false, {(name, false), (name, true)}),
      {},
    );
  }

  List<DeclarationSymbol> _collect(
    HeimdallSourceFile file,
    NamespaceVisibility requested,
    Map<HeimdallSourceFile, NamespaceVisibility> visited,
  ) {
    if (!requested.open && file.exportDirectives.isEmpty && !requested.names.any((entry) => file.libraryNames.contains(entry.$1))) {
      return const [];
    }
    final seen = visited[file] ?? const NamespaceVisibility(false, {});
    final pending = requested.difference(seen);
    if (pending.isEmpty) {
      return const [];
    }
    visited[file] = seen.union(pending);
    final local = {
      ...declaredSymbols(file).where((symbol) => symbol._isPublic),
      for (final part in file.partDirectives)
        for (final target in _project.resolveDirective(part).targetFiles) ...declaredSymbols(target).where((symbol) => symbol._isPublic),
    };
    if (file.exportDirectives.isEmpty) {
      return List.unmodifiable(local.where((symbol) => pending.contains((symbol.name, symbol.kind == DeclarationSymbolKind.setter))));
    }
    // Getters and setters have separate namespace entries. A variable declares
    // a getter and, when mutable, a setter as well.
    final localNames = {
      for (final symbol in local) ...[
        (symbol.name, symbol.kind == DeclarationSymbolKind.setter),
        if (symbol.declaresSetter) (symbol.name, true),
      ],
    };
    final inherited = pending.without(localNames);
    final symbols = {
      for (final symbol in local)
        if (pending.contains((symbol.name, symbol.kind == DeclarationSymbolKind.setter))) symbol,
    };
    for (final export in file.exportDirectives) {
      final allowed = inherited.restrict(export.combinators);
      if (allowed.isEmpty) {
        continue;
      }
      for (final target in _project.resolveDirective(export).targetFiles) {
        symbols.addAll(_collect(target, allowed, visited));
      }
    }
    return List.unmodifiable(symbols);
  }

  /// Names visible through a specific conditional branch of a directive.
  /// [directive] supplies import/export combinators; [target] is the imported
  /// file for that URI branch. Part directives expose private symbols too.
  /// Results are computed for this query and cannot be modified.
  /// An optional [name] avoids materializing unrelated exported symbols.
  List<DeclarationSymbol> visibleSymbols(Directive directive, HeimdallSourceFile target, {String? name}) {
    const DependencyProcessor().sourceOfDirective(_project, directive);

    if (directive is PartDirective) {
      final symbols = declaredSymbols(target);
      return name == null ? symbols : List.unmodifiable(symbols.where((symbol) => symbol.name == name));
    }

    final symbols = exportedSymbols(target, name: name);
    return switch (directive) {
      ImportDirective(:final combinators) || ExportDirective(:final combinators) => _applyCombinators(symbols, combinators),
      _ => symbols,
    };
  }

  /// Type projection of a library's exported namespace.
  List<CompilationUnitMember> exportedTypes(HeimdallSourceFile file) => _typeNodes(exportedSymbols(file));

  /// Type projection for one local directive branch.
  List<CompilationUnitMember> visibleTypes(Directive directive, HeimdallSourceFile target, {String? name}) =>
      _typeNodes(visibleSymbols(directive, target, name: name));

  /// Combines conditional branches while retaining each declaration once.
  List<CompilationUnitMember> typesThrough(Directive directive, {String? name}) => List.unmodifiable(
    typeModelsThrough(directive, name: name).map((model) => model.node),
  );

  /// Keeps canonical owners when a caller needs the members of a visible type.
  @internal
  List<HeimdallDeclaration> typeModelsThrough(Directive directive, {String? name}) => List.unmodifiable({
    for (final target in _project.resolveDirective(directive).targetFiles)
      for (final symbol in visibleSymbols(directive, target, name: name))
        if (symbol.kind == DeclarationSymbolKind.type) symbol.declaration,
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
