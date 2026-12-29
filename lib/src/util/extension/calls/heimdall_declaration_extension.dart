import 'package:analyzer/dart/ast/ast.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/extension/expression_extension.dart';
import 'package:heimdall_test/src/util/extension/lookup/compilation_unit_member_extension.dart';
import 'package:heimdall_test/src/util/extension/named_type_extension.dart';

/// Classifies calls in a top-level declaration, including its nested executables.
extension HeimdallDeclarationCallsExtension on HeimdallDeclaration {
  String? _declaredConstructorType(HeimdallProject project, String reference, String? constructorName) {
    final declaration = node.resolveCallType(project, reference).model;
    if (declaration == null ||
        !declaration.isTypeDeclaration ||
        constructorName != null && constructorName != 'new' && !declaration.writtenConstructorNames.contains(constructorName)) {
      return null;
    }
    return reference.split('.').last;
  }

  /// Type name of an explicit instance creation, disambiguating import prefixes.
  String createdType(ConstructorName constructor, HeimdallProject project) {
    final type = constructor.type;
    final prefix = type.importPrefix?.name.lexeme;
    if (prefix == null || constructor.name != null) {
      return type.name.lexeme;
    }
    // Parsing can read `new Product.named()` as the type `Product.named`.
    return _declaredConstructorType(project, type.referenceName, null) ??
        _declaredConstructorType(project, prefix, type.name.lexeme) ??
        type.name.lexeme;
  }

  /// Constructor behind an implicit invocation or a stored constructor tear-off.
  String? invokedConstructorType(MethodInvocation node, HeimdallProject project, {bool Function(String)? test}) {
    if (node.isCascaded) {
      return null;
    }
    final target = node.target;
    if (target == null) {
      final stored = _storedConstructorType(node, project);
      if (stored != null) {
        return stored;
      }
    }

    final name = node.methodName.name;
    // A call like p.Product() or Product.named() can denote either
    // identifier. Stored tear-offs above can use an unrelated local name.
    final (receiver, targetName) = switch (target) {
      null => (null, null),
      SimpleIdentifier(:final name) => (name, name),
      PrefixedIdentifier(:final prefix, :final identifier) => (identifier.name, '${prefix.name}.${identifier.name}'),
      _ => (null, null),
    };
    if (target != null && targetName == null) {
      return null;
    }
    if (test != null && !test(name) && (receiver == null || !test(receiver))) {
      return null;
    }
    if (node.hasValueReceiver(targetName ?? name, project, owner: this)) {
      return null;
    }
    return targetName == null
        ? _declaredConstructorType(project, name, null)
        : _declaredConstructorType(project, '$targetName.$name', null) ?? _declaredConstructorType(project, targetName, name);
  }

  // Follow an immutable local binding in the same block. Mutable variables and
  // arbitrary callback flows need data-flow resolution and remain unknown.
  String? _storedConstructorType(MethodInvocation invocation, HeimdallProject project) {
    final block = invocation.thisOrAncestorOfType<Block>();

    if (block == null) {
      return null;
    }

    for (var scope = invocation.parent; scope != null && !identical(scope, block); scope = scope.parent) {
      // A binding introduced inside these scopes may hide the block local.
      if (scope is FunctionExpression || scope is ForStatement || scope is ForElement || scope is IfStatement || scope is SwitchExpressionCase) {
        return null;
      }
    }

    for (final statement in block.statements) {
      if (statement.offset >= invocation.offset) {
        break;
      }

      if (statement is! VariableDeclarationStatement) {
        continue;
      }

      final variables = statement.variables;
      final variable = variables.variables.where((variable) => variable.name.lexeme == invocation.methodName.name).firstOrNull;

      if (variable == null) {
        continue;
      }

      if (!variables.isFinal && !variables.isConst) {
        return null;
      }

      final initializer = variable.initializer;
      final (reference, constructor) = switch (initializer) {
        ConstructorReference(:final constructorName) => (constructorName.type.referenceName, constructorName.name?.name),
        // Before resolution, Box<int>.new is a property on a FunctionReference.
        PropertyAccess(target: FunctionReference(:final function), :final propertyName) => (function.qualifiedName, propertyName.name),
        PropertyAccess(:PrefixedIdentifier target, :final propertyName) => (target.qualifiedName, propertyName.name),
        PrefixedIdentifier(:final prefix, :final identifier) => (prefix.name, identifier.name),
        _ => (null, null),
      };

      if (reference == null || initializer == null || initializer.hasValueReceiver(reference, project, owner: this)) {
        return null;
      }

      return _declaredConstructorType(project, reference, constructor);
    }

    return null;
  }
}
