import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';

/// A visible value and the original library that resolves its type names.
@internal
typedef StaticValueReference = ({AstNode node, CompilationUnitMember source, ReferenceLibrary? library});

/// Snapshot-owned lexical and import lookup, independent of inferred types.
@internal
final class StaticValueLookup {
  /// Reuses project namespace indexes and reference permissions.
  StaticValueLookup(this.project);

  /// Immutable snapshot whose visible values are queried.
  final HeimdallProject project;
  final _results = <(AstNode, CompilationUnitMember, String, String?, ReferenceLibrary?), StaticValueReference?>{};

  /// Resolves one value without caching inferred or rule-dependent types.
  StaticValueReference? lookup(String name, AstNode use, CompilationUnitMember source, {String? prefix, ReferenceLibrary? library}) {
    final key = (use, source, name, prefix, library);
    if (_results.containsKey(key)) {
      return _results[key];
    }
    return _results[key] = _resolve(name, use, source, prefix: prefix, library: library);
  }

  StaticValueReference? _resolve(String name, AstNode use, CompilationUnitMember source, {String? prefix, ReferenceLibrary? library}) {
    if (prefix == null) {
      final local = _lexicalValue(name, use) ?? _memberValue(name, source);
      if (local != null) {
        return (node: local, source: source, library: library);
      }
    }
    if (library != null) {
      return _libraryValue(library, name, prefix: prefix);
    }
    return _projectValue(name, source, prefix: prefix);
  }

  AstNode? _lexicalValue(String name, AstNode use) {
    for (var scope = use.parent; scope != null; scope = scope.parent) {
      final local = switch (scope) {
        CatchClause() => [scope.exceptionParameter, scope.stackTraceParameter].where((parameter) => parameter?.name.lexeme == name).firstOrNull,
        ForStatement(:final forLoopParts) || ForElement(:final forLoopParts) => _loopValue(name, use, forLoopParts),
        Block() => _blockValue(name, use, scope),
        _ => null,
      };
      if (local != null) {
        return local;
      }
      final parameters = switch (scope) {
        FunctionExpression(:final parameters) || MethodDeclaration(:final parameters) => parameters,
        ConstructorDeclaration(:final parameters) => parameters,
        _ => null,
      };
      final parameter = parameters?.parameters.where((parameter) => parameter.name?.lexeme == name).firstOrNull;
      if (parameter != null) {
        return parameter;
      }
    }
    return null;
  }

  AstNode? _loopValue(String name, AstNode use, ForLoopParts parts) {
    if (parts is ForPartsWithDeclarations) {
      return parts.variables.variables.where((variable) => variable.name.lexeme == name).firstOrNull;
    }
    if (parts is ForEachPartsWithDeclaration && !parts.iterable.containsNode(use) && parts.loopVariable.name.lexeme == name) {
      return parts.loopVariable;
    }
    return null;
  }

  AstNode? _blockValue(String name, AstNode use, Block block) {
    for (final statement in block.statements.reversed) {
      if (statement is FunctionDeclarationStatement && statement.functionDeclaration.name.lexeme == name) {
        return statement.functionDeclaration;
      }
      if (statement is VariableDeclarationStatement && statement.offset < use.offset) {
        final variable = statement.variables.variables.where((variable) => variable.name.lexeme == name).firstOrNull;
        if (variable != null) {
          return variable;
        }
      }
    }
    return null;
  }

  AstNode? _memberValue(String name, CompilationUnitMember source) {
    final field = source.fieldVariables.where((variable) => variable.name.lexeme == name).firstOrNull;
    return field ?? source.methods.where((method) => method.name.lexeme == name && !method.isSetter).firstOrNull;
  }

  StaticValueReference? _projectValue(String name, CompilationUnitMember source, {String? prefix}) {
    final scope = project.libraryScopes.scopeOf(project.declarationOf(source).file);
    if (prefix == null) {
      for (final file in scope.files) {
        final found = _declaredValue(file.declarations, name, null);
        if (found != null) {
          return found;
        }
      }
      if (scope.names.contains(name)) {
        return null;
      }
    }
    if (name.startsWith('_')) {
      return null;
    }
    final candidates = <AstNode, StaticValueReference>{};
    for (final directive in scope.dependencies.whereType<ImportDirective>()) {
      if (directive.prefix?.name != prefix || !_exposes(directive.combinators, name)) {
        continue;
      }
      for (final target in project.dependencyOf(directive).targetFiles) {
        for (final symbol in project.declarationNamespace.visibleSymbols(directive, target).where((symbol) => symbol.name == name)) {
          final found = _declaredValue([symbol.declaration.node], name, null);
          if (found != null) {
            candidates[found.node] = found;
          }
        }
      }
      for (final uri in directive.targetUris) {
        final external = project.referenceLibrariesFor(project.declarationOf(source).file).library(uri);
        final found = external == null ? null : _libraryValue(external, name, exportedOnly: true);
        if (found != null) {
          candidates[found.node] = found;
        }
      }
    }
    return candidates.length == 1 ? candidates.values.single : null;
  }

  StaticValueReference? _declaredValue(Iterable<CompilationUnitMember> declarations, String name, ReferenceLibrary? library) {
    for (final declaration in declarations) {
      if (declaration is FunctionDeclaration && declaration.name.lexeme == name && !declaration.isSetter) {
        return (node: declaration, source: declaration, library: library);
      }
      if (declaration is TopLevelVariableDeclaration) {
        final variable = declaration.variables.variables.where((variable) => variable.name.lexeme == name).firstOrNull;
        if (variable != null) {
          return (node: variable, source: declaration, library: library);
        }
      }
    }
    return null;
  }

  StaticValueReference? _libraryValue(
    ReferenceLibrary library,
    String name, {
    String? prefix,
    bool exportedOnly = false,
    Set<ReferenceLibrary>? visiting,
  }) {
    if (exportedOnly && name.startsWith('_')) {
      return null;
    }
    final active = visiting ?? <ReferenceLibrary>{};
    if (!active.add(library)) {
      return null;
    }
    try {
      if (prefix == null) {
        final own = _declaredValue(library.units.expand((unit) => unit.declarations), name, library);
        if (own != null) {
          return own;
        }
        if (_declaresType(library, name)) {
          return null;
        }
      }
      final candidates = <AstNode, StaticValueReference>{};
      for (final directive in library.units.expand((unit) => unit.directives)) {
        if (!_followsDirective(directive, prefix: prefix, exportedOnly: exportedOnly)) {
          continue;
        }
        final combinators = switch (directive) {
          ImportDirective(:final combinators) || ExportDirective(:final combinators) => combinators,
          _ => <Combinator>[],
        };
        if (!_exposes(combinators, name)) {
          continue;
        }
        for (final uri in directive.targetUris) {
          final target = library.importer.library(Uri.parse(library.uri).resolve(uri).toString());
          final found = target == null ? null : _libraryValue(target, name, exportedOnly: true, visiting: active);
          if (found != null) {
            candidates[found.node] = found;
          }
        }
      }
      return candidates.length == 1 ? candidates.values.single : null;
    } finally {
      active.remove(library);
    }
  }

  bool _declaresType(ReferenceLibrary library, String name) {
    return library.units.expand((unit) => unit.declarations).any((declaration) {
      final isType =
          declaration is ClassDeclaration ||
          declaration is ClassTypeAlias ||
          declaration is TypeAlias ||
          declaration is MixinDeclaration ||
          declaration is EnumDeclaration ||
          declaration is ExtensionTypeDeclaration;
      return isType && declaration.name == name;
    });
  }

  bool _followsDirective(Directive directive, {required String? prefix, required bool exportedOnly}) {
    if (prefix != null) {
      return directive is ImportDirective && directive.prefix?.name == prefix;
    }
    if (exportedOnly) {
      return directive is ExportDirective;
    }
    return directive is ImportDirective && directive.prefix == null;
  }

  bool _exposes(Iterable<Combinator> combinators, String name) => combinators.every(
    (combinator) => switch (combinator) {
      ShowCombinator() => combinator.shownNames.any((identifier) => identifier.name == name),
      HideCombinator() => !combinator.hiddenNames.any((identifier) => identifier.name == name),
    },
  );
}
