import 'package:analyzer/dart/ast/visitor.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';

/// Names forwarded from matching parameters to named arguments of a returned
/// constructor of the owning class.
@internal
final class ReturnedConstructorParameterIndex {
  /// Collects supported constructor returns from [roots].
  ///
  /// [roots] are executable roots from one method/getter; nested function returns
  /// are excluded. [owner] supplies the enclosing type and its constructors,
  /// distinguishing named constructors from static calls. [parameterNames] lists
  /// that member's parameters: only same-named parameters forwarded to named
  /// arguments count as updates.
  /// Unknown return expressions contribute no updates; the result is immutable.
  ReturnedConstructorParameterIndex(Iterable<AstNode> roots, {required CompilationUnitMember owner, required Set<String> parameterNames}) {
    final constructors = owner.constructors;
    final names = {
      for (final constructor in constructors) constructor.name?.lexeme ?? '',
      if (constructors.isEmpty || owner is ExtensionTypeDeclaration) '',
    };
    final visitor = _ReturnVisitor(owner.name, names, parameterNames);
    for (final root in roots) {
      root.accept(visitor);
    }
    fieldsUpdatedInEveryReturn = visitor.returns.isEmpty
        ? const {}
        : Set.unmodifiable(visitor.returns.skip(1).fold<Set<String>>({...visitor.returns.first}, (shared, fields) => shared..retainAll(fields)));
  }

  /// Field names forwarded in every return. Unsupported return expressions
  /// contribute an empty set so they cannot produce a false pass.
  late final Set<String> fieldsUpdatedInEveryReturn;
}

final class _ReturnVisitor extends RecursiveAstVisitor<void> {
  _ReturnVisitor(this.ownerName, this.constructorNames, this.parameterNames);

  final String ownerName;
  final Set<String> constructorNames;
  final Set<String> parameterNames;
  final returns = <Set<String>>[];

  @override
  void visitExpressionFunctionBody(ExpressionFunctionBody node) => _collect(node.expression);

  @override
  void visitReturnStatement(ReturnStatement node) {
    final expression = node.expression;
    if (expression == null) {
      returns.add({});
    } else {
      _collect(expression);
    }
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {}

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {}

  @override
  void visitTryStatement(TryStatement node) {
    final finallyBlock = node.finallyBlock;
    if (finallyBlock != null && finallyBlock.alwaysExits) {
      finallyBlock.accept(this);
    } else {
      super.visitTryStatement(node);
    }
  }

  void _collect(Expression expression) {
    if (expression is ThrowExpression || expression is RethrowExpression) {
      return;
    }
    if (expression is ParenthesizedExpression) {
      _collect(expression.expression);
    } else if (expression is ConditionalExpression) {
      _collect(expression.thenExpression);
      _collect(expression.elseExpression);
    } else if (expression is SwitchExpression) {
      for (final branch in expression.cases) {
        _collect(branch.expression);
      }
    } else {
      final arguments = switch (expression) {
        InstanceCreationExpression(:final constructorName, :final argumentList)
            when constructorName.type.name.lexeme == ownerName &&
                    constructorName.type.importPrefix == null &&
                    constructorNames.contains(constructorName.name?.name ?? '') ||
                constructorName.type.importPrefix?.name.lexeme == ownerName &&
                    constructorName.name == null &&
                    constructorNames.contains(constructorName.type.name.lexeme) =>
          argumentList,
        MethodInvocation(:final target, :final methodName, :final argumentList)
            when target == null && methodName.name == ownerName && constructorNames.contains('') && !methodName.isShadowedValueName(ownerName) =>
          argumentList,
        MethodInvocation(:final target, :final methodName, :final argumentList)
            when target is SimpleIdentifier &&
                target.name == ownerName &&
                constructorNames.contains(methodName.name == 'new' ? '' : methodName.name) &&
                !target.isShadowedValueName(ownerName) =>
          argumentList,
        _ => null,
      };
      if (arguments == null) {
        returns.add({});
        return;
      }
      final forwarded = <String>{};
      for (final argument in arguments.arguments.whereType<NamedArgument>()) {
        final name = argument.name.lexeme;
        if (parameterNames.contains(name) && _forwardsParameter(argument.argumentExpression, name)) {
          forwarded.add(name);
        }
      }
      returns.add(forwarded);
    }
  }
}

bool _forwardsParameter(Expression expression, String name) {
  if (expression is ParenthesizedExpression) {
    return _forwardsParameter(expression.expression, name);
  }
  if (expression is SimpleIdentifier) {
    return expression.name == name && !_hasLocalShadow(expression);
  }
  if (expression is BinaryExpression && expression.operator.lexeme == '??') {
    return _forwardsParameter(expression.leftOperand, name) && _isCurrentField(expression.rightOperand, name);
  }
  return false;
}

bool _isCurrentField(Expression expression, String name) {
  if (expression is ParenthesizedExpression) {
    return _isCurrentField(expression.expression, name);
  }
  return expression is PropertyAccess && expression.target is ThisExpression && expression.propertyName.name == name;
}

bool _hasLocalShadow(SimpleIdentifier identifier) {
  for (var parent = identifier.parent; parent != null; parent = parent.parent) {
    if (parent is MethodDeclaration) {
      return false;
    }
    if (parent is Block) {
      for (final statement in parent.statements) {
        if (statement.offset >= identifier.offset) {
          break;
        }
        if (statement is VariableDeclarationStatement && statement.variables.variables.any((variable) => variable.name.lexeme == identifier.name)) {
          return true;
        }
        if (statement is FunctionDeclarationStatement && statement.functionDeclaration.name.lexeme == identifier.name) {
          return true;
        }
        if (statement is PatternVariableDeclarationStatement && statement.declaration.pattern.declaresName(identifier.name)) {
          return true;
        }
      }
    }
    if (parent is ForStatement && parent.forLoopParts.declaresName(identifier.name)) {
      return true;
    }
    if (parent is CatchClause &&
        (parent.exceptionParameter?.name.lexeme == identifier.name || parent.stackTraceParameter?.name.lexeme == identifier.name)) {
      return true;
    }
    if (parent is IfStatement &&
        parent.caseClause != null &&
        parent.thenStatement.offset <= identifier.offset &&
        identifier.end <= parent.thenStatement.end &&
        (parent.caseClause!).declaresName(identifier.name)) {
      return true;
    }
    if (parent is SwitchPatternCase && parent.guardedPattern.pattern.declaresName(identifier.name)) {
      return true;
    }
    if (parent is SwitchExpressionCase && parent.guardedPattern.pattern.declaresName(identifier.name)) {
      return true;
    }
  }
  return false;
}
