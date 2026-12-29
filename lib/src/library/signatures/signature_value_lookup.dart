import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';

/// Finds values visible to one public signature, including pattern bindings.
@internal
final class SignatureValueLookup {
  const SignatureValueLookup(this._project, this._subject);

  final HeimdallProject _project;
  final HeimdallDeclaration _subject;

  /// The rule already supplied the canonical model of the current subject.
  HeimdallDeclaration modelOf(CompilationUnitMember origin) {
    if (identical(origin, _subject.node)) {
      return _subject;
    }

    return _project.declarationOf(origin);
  }

  /// Searches lexical bindings before members, library values and imports.
  AstNode? lookup(String name, AstNode use, CompilationUnitMember origin) {
    for (var scope = use.parent; scope != null; scope = scope.parent) {
      if (scope is CatchClause) {
        if (scope.exceptionParameter?.name.lexeme == name) {
          return scope.exceptionType ?? scope.exceptionParameter;
        }

        if (scope.stackTraceParameter?.name.lexeme == name) {
          return scope.stackTraceParameter;
        }
      }

      if (scope is Block) {
        for (final statement in scope.statements.reversed) {
          if (statement is FunctionDeclarationStatement && statement.functionDeclaration.name.lexeme == name) {
            return statement.functionDeclaration;
          }

          if (statement.offset >= use.offset) {
            continue;
          }

          if (statement is VariableDeclarationStatement) {
            for (final variable in statement.variables.variables) {
              if (variable.name.lexeme == name) {
                return variable;
              }
            }
          }

          if (statement is PatternVariableDeclarationStatement && statement.declaration.pattern.declaresPatternName(name)) {
            return _patternVariable(statement.declaration.pattern, name);
          }
        }
      }

      if (scope is IfStatement &&
          scope.caseClause != null &&
          scope.thenStatement.containsNode(use) &&
          (scope.caseClause!).declaresPatternName(name)) {
        return scope.expression;
      }

      if (scope is IfElement && scope.thenElement.containsNode(use) && (scope.caseClause?.declaresPatternName(name) ?? false)) {
        return scope.expression;
      }

      if (scope is SwitchPatternCase && scope.guardedPattern.pattern.declaresPatternName(name)) {
        for (var parent = scope.parent; parent != null; parent = parent.parent) {
          if (parent is SwitchStatement) {
            return parent.expression;
          }
        }
      }

      if (scope is SwitchExpressionCase && scope.guardedPattern.pattern.declaresPatternName(name)) {
        for (var parent = scope.parent; parent != null; parent = parent.parent) {
          if (parent is SwitchExpression) {
            return parent.expression;
          }
        }
      }

      if (scope is ForStatement || scope is ForElement) {
        final parts = scope is ForStatement ? scope.forLoopParts : (scope as ForElement).forLoopParts;

        if (parts is ForEachParts && !parts.iterable.containsNode(use)) {
          if (parts is ForEachPartsWithDeclaration && parts.loopVariable.name.lexeme == name) {
            return parts.loopVariable.type ?? parts.iterable;
          }

          if (parts is ForEachPartsWithPattern && parts.pattern.declaresPatternName(name)) {
            return parts.iterable;
          }
        }

        if (parts is ForPartsWithDeclarations) {
          for (final variable in parts.variables.variables) {
            if (variable.name.lexeme == name) {
              return variable;
            }
          }
        }

        if (parts is ForPartsWithPattern && parts.variables.pattern.declaresPatternName(name)) {
          return parts.variables.expression;
        }
      }

      final parameters = switch (scope) {
        FunctionExpression(:final parameters) => parameters,
        MethodDeclaration(:final parameters) => parameters,
        ConstructorDeclaration(:final parameters) => parameters,
        _ => null,
      };

      for (final parameter in parameters?.parameters ?? <FormalParameter>[]) {
        if (parameter.name?.lexeme == name) {
          return parameter;
        }
      }
    }

    final model = modelOf(origin);

    for (final variable in model.fieldVariables) {
      if (variable.name.lexeme == name) {
        return variable;
      }
    }

    for (final method in model.methods) {
      if (method.name.lexeme == name) {
        return method;
      }
    }

    for (final declaration in model.unit.libraryUnits.expand((file) => file.declarations)) {
      if (declaration is FunctionDeclaration && declaration.name.lexeme == name) {
        return declaration;
      }

      if (declaration is TopLevelVariableDeclaration) {
        for (final variable in declaration.variables.variables) {
          if (variable.name.lexeme == name) {
            return variable;
          }
        }
      }
    }

    return importedValue(name, model.unit);
  }

  /// Ambiguous imports cannot establish the type of a reference.
  AstNode? importedValue(String name, HeimdallSourceFile scope, {String? prefix}) {
    if (name.startsWith('_')) {
      return null;
    }

    bool exposes(Iterable<Combinator> combinators) => combinators.every(
      (combinator) => switch (combinator) {
        ShowCombinator() => combinator.shownNames.any((identifier) => identifier.name == name),
        HideCombinator() => !combinator.hiddenNames.any((identifier) => identifier.name == name),
      },
    );

    final candidates = <AstNode>{};
    final visited = <String>{};

    void collect(HeimdallSourceFile file) {
      if (!visited.add(file.absolutePath)) {
        return;
      }

      for (final declaration in file.declarations) {
        if (declaration is FunctionDeclaration && declaration.name.lexeme == name) {
          candidates.add(declaration);
        }

        if (declaration is TopLevelVariableDeclaration) {
          candidates.addAll(declaration.variables.variables.where((variable) => variable.name.lexeme == name));
        }
      }

      file.partUnits.forEach(collect);

      for (final export in file.exportDirectives.where((export) => exposes(export.combinators))) {
        _project.resolveDirective(export).targetFiles.forEach(collect);
      }
    }

    for (final import in scope.libraryDependencies.whereType<ImportDirective>()) {
      if (import.prefix?.name == prefix && exposes(import.combinators)) {
        _project.resolveDirective(import).targetFiles.forEach(collect);
      }
    }

    return candidates.length == 1 ? candidates.single : null;
  }

  DeclaredVariablePattern? _patternVariable(AstNode pattern, String name) {
    if (pattern is DeclaredVariablePattern && pattern.name.lexeme == name) {
      return pattern;
    }

    for (final child in pattern.childEntities.whereType<AstNode>()) {
      final found = _patternVariable(child, name);

      if (found != null) {
        return found;
      }
    }

    return null;
  }
}
