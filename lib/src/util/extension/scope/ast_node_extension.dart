import 'package:heimdall_test/src/core.dart';
import 'package:heimdall_test/src/util/extension/lookup/compilation_unit_member_extension.dart';
import 'package:heimdall_test/src/util/extension/named_type_extension.dart';

/// Scope queries for [AstNode] nodes.
extension AstNodeScopeExtension on AstNode {
  /// Whether a local binding, member, or library value hides [targetType].
  ///
  /// Shared by constructor, static-call and imported-value queries so these
  /// analyses agree on lexical scope and inherited members.
  bool hasValueReceiver(String targetType, HeimdallProject project, {HeimdallDeclaration? owner}) {
    final name = targetType.split('.').first;

    if (isShadowedValueName(name)) {
      return true;
    }

    // Local functions have no top-level model. Only climb the AST for callers
    // that start with a standalone node.
    final model = owner ?? _enclosingDeclaration(project);
    return model != null &&
        (model.unit.topLevelValueNames.contains(name) || _AstNodeExtensionSyntax._valueMembersDeclareInHierarchy(model, name, project, {}));
  }

  HeimdallDeclaration? _enclosingDeclaration(HeimdallProject project) {
    for (var ancestor = parent; ancestor != null; ancestor = ancestor.parent) {
      if (ancestor is CompilationUnitMember && ancestor.parent is CompilationUnit) {
        return project.declarationOf(ancestor);
      }
    }
    return null;
  }

  /// Whether a lexical binding hides [name] at this node.
  bool isShadowedValueName(String name) {
    for (var ancestor = parent; ancestor != null; ancestor = ancestor.parent) {
      final parameters = switch (ancestor) {
        ClassMember() => ancestor.formalParameters,
        FunctionExpression() => ancestor.parameters?.parameters,
        _ => null,
      };
      if (parameters != null && parameters.any((parameter) => parameter.name?.lexeme == name)) {
        return true;
      }

      if (ancestor is Block) {
        for (final statement in ancestor.statements) {
          if (statement is FunctionDeclarationStatement && statement.functionDeclaration.name.lexeme == name) {
            return true;
          }

          if (statement.offset >= offset) {
            break;
          }

          if (statement is VariableDeclarationStatement && statement.variables.variables.any((variable) => variable.name.lexeme == name)) {
            return true;
          }

          if (statement is PatternVariableDeclarationStatement && statement.declaration.pattern.declaresName(name)) {
            return true;
          }
        }
      }

      if (ancestor is ForStatement &&
          !_AstNodeExtensionSyntax._insideForEachIterable(ancestor.forLoopParts, this) &&
          _AstNodeExtensionSyntax._loopDeclaresName(ancestor.forLoopParts, name)) {
        return true;
      }

      if (ancestor is ForElement &&
          !_AstNodeExtensionSyntax._insideForEachIterable(ancestor.forLoopParts, this) &&
          _AstNodeExtensionSyntax._loopDeclaresName(ancestor.forLoopParts, name)) {
        return true;
      }

      if (ancestor is IfStatement &&
          ancestor.caseClause != null &&
          (ancestor.thenStatement.containsNode(this) || (ancestor.caseClause!).containsNode(this)) &&
          (ancestor.caseClause!).declaresName(name)) {
        return true;
      }

      if (ancestor is IfElement &&
          ancestor.caseClause != null &&
          (ancestor.thenElement.containsNode(this) || (ancestor.caseClause!).containsNode(this)) &&
          (ancestor.caseClause!).declaresName(name)) {
        return true;
      }

      if (ancestor is CatchClause && (ancestor.exceptionParameter?.name.lexeme == name || ancestor.stackTraceParameter?.name.lexeme == name)) {
        return true;
      }

      if (ancestor is SwitchPatternCase && ancestor.guardedPattern.pattern.declaresName(name)) {
        return true;
      }

      if (ancestor is SwitchExpressionCase && ancestor.guardedPattern.pattern.declaresName(name)) {
        return true;
      }
    }

    return false;
  }
}

/// Stateless source operations; no computed result is retained.
abstract final class _AstNodeExtensionSyntax {
  static bool _insideForEachIterable(ForLoopParts parts, AstNode node) => parts is ForEachParts && parts.iterable.containsNode(node);

  static bool _loopDeclaresName(ForLoopParts parts, String name) => switch (parts) {
    ForEachPartsWithDeclaration(:final loopVariable) => loopVariable.name.lexeme == name,
    ForEachPartsWithPattern(:final pattern) => pattern.declaresName(name),
    ForPartsWithDeclarations(:final variables) => variables.variables.any((variable) => variable.name.lexeme == name),
    ForPartsWithPattern(:final variables) => variables.pattern.declaresName(name),
    _ => false,
  };

  static bool _valueMembersDeclareInHierarchy(
    HeimdallDeclaration declaration,
    String name,
    HeimdallProject project,
    Set<HeimdallDeclaration> visited, {
    bool inherited = false,
  }) {
    final owner = declaration.node;
    if (!visited.add(declaration)) {
      return false;
    }

    final names = inherited ? declaration.instanceMemberNames : declaration.declaredValueNames;
    if (names.contains(name)) {
      return true;
    }

    if (declaration.primaryConstructor?.formalParameters.parameters.any((parameter) => parameter.name?.lexeme == name) ?? false) {
      return true;
    }

    for (final type in declaration.declaredParentTypes) {
      if (type.parent is ImplementsClause) {
        continue;
      }

      final inherited = owner.declarationModelNamed(project, type.referenceName);

      if (inherited != null && _AstNodeExtensionSyntax._valueMembersDeclareInHierarchy(inherited, name, project, visited, inherited: true)) {
        return true;
      }
    }

    return false;
  }
}
