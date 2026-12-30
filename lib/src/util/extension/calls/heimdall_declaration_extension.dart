import 'package:analyzer/dart/ast/ast.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/analysis/type_name_query.dart';
import 'package:heimdall_test/src/util/analysis/type_relations.dart';
import 'package:heimdall_test/src/util/extension/expression_extension.dart';
import 'package:heimdall_test/src/util/extension/lookup/compilation_unit_member_extension.dart';
import 'package:heimdall_test/src/util/extension/named_type_extension.dart';
import 'package:heimdall_test/src/util/type_use.dart';

/// Classifies calls in a top-level declaration, including its nested executables.
extension HeimdallDeclarationCallsExtension on HeimdallDeclaration {
  /// Matches the receiver of a constructor, keeping the written call's name
  /// and arguments even when its type matches through an ancestor.
  bool matchesConstructorCall(
    Expression expression,
    HeimdallProject project,
    bool Function(String) test, {
    required TypeResolution resolution,
    String? fromPackage,
    String? constructorName,
    bool includeTypeArguments = true,
    bool storedOnly = false,
  }) {
    bool isPrefix(String value) => unit.libraryDependencies.whereType<ImportDirective>().any((directive) => directive.prefix?.name == value);
    final String reference;
    final String constructor;
    final TypeArgumentList? arguments;
    switch (expression) {
      case InstanceCreationExpression(:final constructorName):
        final type = constructorName.type;
        final prefix = type.importPrefix?.name.lexeme;
        if (prefix != null && constructorName.name == null && !isPrefix(prefix)) {
          reference = prefix;
          constructor = type.name.lexeme;
        } else {
          reference = type.referenceName;
          constructor = constructorName.name?.name ?? '';
        }
        arguments = type.typeArguments;
      case MethodInvocation() when !expression.isCascaded:
        final target = expression.target.qualifiedName;
        if (expression.target != null && target == null) {
          return false;
        }
        final name = expression.methodName.name;
        final stored = target == null && resolution != TypeResolution.textual ? _storedConstructor(expression, project) : null;
        if (stored != null) {
          reference = stored.$1;
          constructor = stored.$2 == 'new' ? '' : stored.$2;
        } else if (storedOnly) {
          return false;
        } else if (target == null || isPrefix(target)) {
          reference = target == null ? name : '$target.$name';
          constructor = '';
        } else {
          reference = target;
          constructor = name;
        }
        arguments = stored?.$3 ?? expression.typeArguments;
        if (stored == null && resolution != TypeResolution.textual && expression.hasValueReceiver(reference, project, owner: this)) {
          return false;
        }
      default:
        return false;
    }
    if (constructorName != null && constructor != constructorName) {
      return false;
    }
    if (resolution == TypeResolution.textual) {
      final suffix = includeTypeArguments ? arguments?.toSource() ?? '' : '';
      final dot = reference.lastIndexOf('.');
      return test('$reference$suffix') || dot >= 0 && test('${reference.substring(dot + 1)}$suffix');
    }
    final type = TypeUse(
      name: reference,
      source: node,
      arguments: arguments == null
          ? const []
          : [
              for (final argument in arguments.arguments) TypeUse.fromAnnotation(annotation: argument, source: node),
            ],
    );
    final resolved = TypeRelations.resolveRelationshipType(type, project);
    final declaration = resolved?.reference?.model;
    if (declaration == null || !declaration.isTypeDeclaration) {
      return false;
    }
    final constructors = declaration.writtenConstructorNames;
    if (declaration.node is ClassTypeAlias) {
      if (!_forwardsConstructor(project, resolved!, constructor)) {
        return false;
      }
    } else if (!(constructor.isEmpty && declaration.node is ClassDeclaration && constructors.isEmpty) &&
        !constructors.contains(constructor.isEmpty ? 'new' : constructor)) {
      return false;
    }
    final query = TypeNameQuery(project, resolution, fromPackage, includeTypeArguments: includeTypeArguments);
    return query.names(type, resolved: resolved).any(test);
  }

  // A named mixin application forwards accessible generative constructors.
  // Follow the superclass only, keeping the original receiver for name tests.
  bool _forwardsConstructor(HeimdallProject project, ResolvedTypeUse receiver, String name) {
    var current = receiver;
    final seen = <CompilationUnitMember>{};
    while (current.reference?.declaration is ClassTypeAlias) {
      final alias = current.reference!.declaration as ClassTypeAlias;
      if (!seen.add(alias) || name.startsWith('_') && current.reference?.model?.unit.libraryUri != unit.libraryUri) {
        return false;
      }
      final origin = current.reference!;
      final parent = TypeRelations.annotation(alias.superclass, origin).substitute(substitutions: TypeRelations.bindings(current.type, origin));
      final next = TypeRelations.resolveRelationshipType(parent, project);
      if (next == null) {
        return false;
      }
      current = next;
    }
    final base = current.reference?.model;
    if (base == null || base.node is! ClassDeclaration || name.startsWith('_') && base.unit.libraryUri != unit.libraryUri) {
      return false;
    }
    return base.constructors.isEmpty
        ? name.isEmpty || name == 'new'
        : base.constructors.any((ctor) => ctor.factoryKeyword == null && (ctor.name?.lexeme ?? 'new') == (name.isEmpty ? 'new' : name));
  }

  String? _declaredConstructorType(HeimdallProject project, String reference, String? constructorName, {String? fromPackage}) {
    final declaration = node.resolveCallType(project, reference).model;
    if (declaration == null || !declaration.isTypeDeclaration || fromPackage != null && declaration.unit.package.name != fromPackage) {
      return null;
    }
    if (declaration.node is ClassTypeAlias) {
      final receiver = TypeRelations.resolveRelationshipType(TypeUse(name: reference, source: node), project);
      if (receiver == null || !_forwardsConstructor(project, receiver, constructorName ?? 'new')) {
        return null;
      }
    } else if (constructorName != null && constructorName != 'new' && !declaration.writtenConstructorNames.contains(constructorName)) {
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
  String? invokedConstructorType(MethodInvocation node, HeimdallProject project, {bool Function(String)? test, String? fromPackage}) {
    if (node.isCascaded) {
      return null;
    }
    final target = node.target;
    if (target == null) {
      final stored = _storedConstructor(node, project);
      if (stored != null) {
        return _declaredConstructorType(project, stored.$1, stored.$2, fromPackage: fromPackage);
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
        ? _declaredConstructorType(project, name, null, fromPackage: fromPackage)
        : _declaredConstructorType(project, '$targetName.$name', null, fromPackage: fromPackage) ??
              _declaredConstructorType(project, targetName, name, fromPackage: fromPackage);
  }

  // Follow an immutable local binding in the same block. Mutable variables and
  // arbitrary callback flows need data-flow resolution and remain unknown.
  (String, String, TypeArgumentList?)? _storedConstructor(MethodInvocation invocation, HeimdallProject project) {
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
      final (reference, constructor, arguments) = switch (initializer) {
        ConstructorReference(:final constructorName) => (
          constructorName.type.referenceName,
          constructorName.name?.name,
          constructorName.type.typeArguments,
        ),
        // Before resolution, Box<int>.new is a property on a FunctionReference.
        PropertyAccess(target: FunctionReference(:final function, :final typeArguments), :final propertyName) => (
          function.qualifiedName,
          propertyName.name,
          typeArguments,
        ),
        PropertyAccess(:PrefixedIdentifier target, :final propertyName) => (target.qualifiedName, propertyName.name, null),
        PrefixedIdentifier(:final prefix, :final identifier) => (prefix.name, identifier.name, null),
        _ => (null, null, null),
      };

      if (reference == null || initializer == null || initializer.hasValueReceiver(reference, project, owner: this)) {
        return null;
      }

      return (reference, constructor ?? 'new', arguments);
    }

    return null;
  }
}
