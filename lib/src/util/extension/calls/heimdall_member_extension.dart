import 'package:analyzer/dart/ast/ast.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/extension/calls/heimdall_declaration_extension.dart';

/// Call queries scoped to the executable syntax of one member.
extension HeimdallMemberCallsExtension on HeimdallMember {
  /// Returns the first matching invocation, excluding constructors when resolved.
  MethodInvocation? methodInvocationWhere(
    bool Function(String methodName) test, {
    HeimdallProject? project,
  }) {
    for (final call in executableExpressions.whereType<MethodInvocation>()) {
      if (test(call.methodName.name) && (project == null || owner.invokedConstructorType(call, project) == null)) {
        return call;
      }
    }
    return null;
  }

  /// Returns the first matching constructor call in source order.
  AstNode? constructorCallWhere(HeimdallProject project, bool Function(String typeName) test) {
    // Super and redirecting initializers are roots, not expressions.
    final initializer = isConstructor ? _matchingInitializer(test) : null;
    for (final expression in executableExpressions) {
      if (initializer != null && initializer.offset <= expression.offset) {
        return initializer;
      }
      final type = switch (expression) {
        InstanceCreationExpression() => owner.createdType(expression.constructorName, project),
        MethodInvocation() => owner.invokedConstructorType(expression, project, test: test),
        _ => null,
      };
      if (type != null && test(type)) {
        return expression;
      }
    }
    return initializer;
  }

  AstNode? _matchingInitializer(bool Function(String) test) {
    final declaration = owner.node;
    for (final root in executableRoots) {
      final type = switch (root) {
        SuperConstructorInvocation() when declaration is ClassDeclaration => declaration.extendsClause?.superclass.name.lexeme,
        RedirectingConstructorInvocation() => owner.name,
        _ => null,
      };
      if (type != null && test(type)) {
        return root;
      }
    }
    return null;
  }
}
