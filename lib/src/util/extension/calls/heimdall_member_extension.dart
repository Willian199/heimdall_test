import 'package:analyzer/dart/ast/ast.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/analysis/type_name_query.dart';
import 'package:heimdall_test/src/util/extension/calls/heimdall_declaration_extension.dart';
import 'package:heimdall_test/src/util/extension/lookup/compilation_unit_member_extension.dart';
import 'package:heimdall_test/src/util/extension/named_type_extension.dart';
import 'package:heimdall_test/src/util/type_use.dart';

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
  AstNode? constructorCallWhere(HeimdallProject project, bool Function(String typeName) test, {TypeResolution? resolution, String? fromPackage}) {
    // Super and redirecting initializers are roots, not expressions.
    final initializer = isConstructor ? _matchingInitializer(test, project, resolution, fromPackage) : null;
    for (final expression in executableExpressions) {
      if (initializer != null && initializer.offset <= expression.offset) {
        return initializer;
      }
      if (resolution != null) {
        if (expression is! InstanceCreationExpression && expression is! MethodInvocation) {
          continue;
        }
        if (owner.matchesConstructorCall(expression, project, test, resolution: resolution, fromPackage: fromPackage, includeTypeArguments: false)) {
          return expression;
        }
        continue;
      }
      final type = switch (expression) {
        InstanceCreationExpression() => owner.createdType(expression.constructorName, project),
        MethodInvocation() => owner.invokedConstructorType(expression, project, test: test, fromPackage: fromPackage),
        _ => null,
      };
      if (type != null && test(type)) {
        if (fromPackage != null && expression is InstanceCreationExpression) {
          final written = expression.constructorName.type;
          final reference = type == written.name.lexeme ? written.referenceName : type;
          if (owner.node.resolveCallType(project, reference).model?.unit.package.name != fromPackage) {
            continue;
          }
        }
        return expression;
      }
    }
    return initializer;
  }

  AstNode? _matchingInitializer(bool Function(String) test, HeimdallProject project, TypeResolution? resolution, String? fromPackage) {
    final declaration = owner.node;
    for (final root in executableRoots) {
      if (resolution == TypeResolution.direct || resolution == TypeResolution.hierarchy) {
        final receiver = switch (root) {
          SuperConstructorInvocation() when declaration is ClassDeclaration && declaration.extendsClause != null => TypeUse.fromAnnotation(
            annotation: declaration.extendsClause!.superclass,
            source: declaration,
          ),
          RedirectingConstructorInvocation() => TypeUse(name: owner.name, source: declaration),
          _ => null,
        };
        if (receiver != null && TypeNameQuery(project, resolution, fromPackage, includeTypeArguments: false).names(receiver).any(test)) {
          return root;
        }
        continue;
      }
      final type = switch (root) {
        SuperConstructorInvocation() when declaration is ClassDeclaration => declaration.extendsClause?.superclass.name.lexeme,
        RedirectingConstructorInvocation() => owner.name,
        _ => null,
      };
      if (type != null && test(type)) {
        if (fromPackage != null) {
          final package = root is SuperConstructorInvocation && declaration is ClassDeclaration
              ? declaration.resolveCallType(project, declaration.extendsClause!.superclass.referenceName).model?.unit.package.name
              : owner.unit.package.name;
          if (package != fromPackage) {
            continue;
          }
        }
        return root;
      }
    }
    return null;
  }
}
