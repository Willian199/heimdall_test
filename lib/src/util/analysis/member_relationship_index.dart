import 'package:analyzer/dart/ast/visitor.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';

/// Internal field relationships for a method or getter.
@internal
final class MemberRelationshipIndex {
  /// Collects direct field entries in returned list literals.
  /// [roots] are the executable roots of one method/getter. Nested functions
  /// are excluded so their returns cannot affect the enclosing member. Explicit
  /// `this` references and lexical shadowing are handled syntactically; the
  /// resulting sets are unmodifiable and do not require resolved analyzer types.
  MemberRelationshipIndex(Iterable<AstNode> roots) {
    final visitor = _ReturnVisitor();
    for (final root in roots) {
      root.accept(visitor);
    }
    returnedListFields = Set.unmodifiable(visitor.fields);
    returnedListFieldsInEveryReturn = visitor.returnFields.isEmpty
        ? const {}
        : Set.unmodifiable(
            visitor.returnFields.skip(1).fold<Set<String>>({...visitor.returnFields.first}, (shared, fields) => shared..retainAll(fields)),
          );
  }

  /// Direct field names, excluding shadowed locals and other receivers.
  late final Set<String> returnedListFields;

  /// Direct fields present in every returned list literal. Unknown return
  /// expressions contribute no fields, so they cannot make this check pass.
  /// Collection-if branches are intersected; loops guarantee no elements.
  late final Set<String> returnedListFieldsInEveryReturn;
}

final class _ReturnVisitor extends RecursiveAstVisitor<void> {
  final fields = <String>{};
  final returnFields = <Set<String>>[];

  @override
  void visitExpressionFunctionBody(ExpressionFunctionBody node) => _collect(node.expression);

  @override
  void visitReturnStatement(ReturnStatement node) {
    final expression = node.expression;
    if (expression != null) {
      _collect(expression);
    } else {
      returnFields.add({});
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
    } else if (expression is ListLiteral) {
      final directFields = <String>{};
      for (final element in expression.elements) {
        directFields.addAll(_fieldsInElement(element));
      }
      fields.addAll(directFields);
      returnFields.add({for (final element in expression.elements) ..._guaranteedFieldsInElement(element)});
    } else {
      returnFields.add({});
    }
  }
}

Set<String> _fieldsInElement(CollectionElement element) {
  if (element is Expression) {
    final name = _fieldName(element);
    return name == null ? {} : {name};
  }
  if (element is IfElement) {
    return {
      ..._fieldsInElement(element.thenElement),
      if (element.elseElement != null) ..._fieldsInElement(element.elseElement!),
    };
  }
  if (element is ForElement) {
    return _fieldsInElement(element.body);
  }
  return {};
}

String? _fieldName(Expression expression) {
  if (expression is ParenthesizedExpression) {
    return _fieldName(expression.expression);
  }
  if (expression is PropertyAccess && expression.target is ThisExpression) {
    return expression.propertyName.name;
  }
  if (expression is! SimpleIdentifier || _isShadowed(expression)) {
    return null;
  }
  return expression.name;
}

bool _isShadowed(SimpleIdentifier identifier) {
  final name = identifier.name;
  for (var parent = identifier.parent; parent != null; parent = parent.parent) {
    if (parent is MethodDeclaration) {
      return parent.parameters?.parameters.any((parameter) => parameter.name?.lexeme == name) ?? false;
    }
    if (parent is Block) {
      for (final statement in parent.statements) {
        // A declaration later in the block cannot shadow this reference.
        if (statement.offset >= identifier.offset) {
          break;
        }
        if (statement is VariableDeclarationStatement && statement.variables.variables.any((variable) => variable.name.lexeme == name)) {
          return true;
        }
        if (statement is FunctionDeclarationStatement && statement.functionDeclaration.name.lexeme == name) {
          return true;
        }
        if (statement is PatternVariableDeclarationStatement && statement.declaration.pattern.declaresName(name)) {
          return true;
        }
      }
    }
    if (parent is ForStatement &&
        !(parent.forLoopParts is ForEachParts && (parent.forLoopParts as ForEachParts).iterable.containsNode(identifier)) &&
        parent.forLoopParts.declaresName(name)) {
      return true;
    }
    if (parent is ForElement && parent.forLoopParts.declaresName(name)) {
      return true;
    }
    if (parent is CatchClause && (parent.exceptionParameter?.name.lexeme == name || parent.stackTraceParameter?.name.lexeme == name)) {
      return true;
    }
    if (parent is IfStatement &&
        parent.caseClause != null &&
        parent.thenStatement.offset <= identifier.offset &&
        identifier.end <= parent.thenStatement.end &&
        (parent.caseClause!).declaresName(name)) {
      return true;
    }
    if (parent is SwitchPatternCase && parent.guardedPattern.pattern.declaresName(name)) {
      return true;
    }
    if (parent is IfElement &&
        parent.caseClause != null &&
        parent.thenElement.containsNode(identifier) &&
        parent.caseClause!.guardedPattern.pattern.declaresName(name)) {
      return true;
    }
    if (parent is SwitchExpressionCase && parent.guardedPattern.pattern.declaresName(name)) {
      return true;
    }
  }
  return false;
}

Set<String> _guaranteedFieldsInElement(CollectionElement element) {
  if (element is IfElement) {
    return _guaranteedFieldsInElement(element.thenElement)
      ..retainAll(element.elseElement == null ? <String>{} : _guaranteedFieldsInElement(element.elseElement!));
  }
  if (element is ForElement) {
    return {};
  }
  return _fieldsInElement(element);
}
