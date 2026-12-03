import 'package:analyzer/dart/ast/ast.dart';
import 'package:heimdall_test/src/mapper/model/heimdall_declaration.dart';
import 'package:heimdall_test/src/mapper/model/heimdall_member.dart';
import 'package:heimdall_test/src/mapper/model/heimdall_project.dart';
import 'package:heimdall_test/src/util/extension/expression_extension.dart';
import 'package:heimdall_test/src/util/extension/lookup/compilation_unit_member_extension.dart';
import 'package:heimdall_test/src/util/extension/named_type_extension.dart';
import 'package:heimdall_test/src/util/extension/scope/ast_node_extension.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';

/// Parameters queries for [ClassMember] nodes.
extension ClassMemberParametersExtension on ClassMember {
  /// Resolves an explicit, field-formal or super-formal parameter type name.
  String? resolvedParameterTypeName(FormalParameter parameter, HeimdallProject project) {
    final type = _resolvedParameterType(parameter, member: this, project: project);
    if (type == null) {
      return null;
    }
    return type.annotation is GenericFunctionType ? 'Function${type.nullable ? '?' : ''}' : type.text;
  }

  /// Returns whether this node receives a parameter whose resolved type name satisfies [test].
  bool receivesResolvedParameterTypeNameWhere(
    HeimdallProject project,
    bool Function(String typeName) test,
  ) {
    return parameters.any((parameter) {
      final typeName = resolvedParameterTypeName(parameter, project);
      return typeName != null && test(typeName);
    });
  }

  /// Returns whether this node receives a parameter whose resolved type is assignable to [typeName].
  bool receivesParameterAssignableTo(
    HeimdallProject project,
    String typeName,
  ) {
    return parameters.any((parameter) {
      final actual = _resolvedParameterType(
        parameter,
        member: this,
        project: project,
      );

      if (actual == null) {
        return false;
      }

      return TypeAssignability.isAssignableTypeUse(actual, TypeUse.parse(typeName, owner), project);
    });
  }
}

TypeUse? _resolvedParameterType(
  FormalParameter parameter, {
  required ClassMember member,
  required HeimdallProject project,
  Set<(CompilationUnitMember, String, String)>? visited,
  Map<String, TypeUse> substitutions = const {},
}) {
  final source = member.owner;
  final suffix = parameter.functionTypedSuffix;
  if (suffix != null) {
    return TypeUse('Function', const [], suffix.question != null, source);
  }
  final type = parameter.type;
  if (type != null) {
    final bindings = {...substitutions};
    if (member is MethodDeclaration) {
      for (final formal in member.typeParameters?.typeParameters ?? <TypeParameter>[]) {
        bindings[formal.name.lexeme] = TypeUse.forParameter(formal, source, bindings);
      }
    }
    return TypeUse.fromAnnotation(type, source).substitute(bindings);
  }

  return switch (parameter) {
    FieldFormalParameter(:final name) => _fieldType(member.owner, name.lexeme, project, substitutions),
    SuperFormalParameter(:final name) => _superParameterType(
      member,
      project,
      name.lexeme,
      visited ?? {},
      substitutions,
    ),
    _ => null,
  };
}

TypeUse? _fieldType(CompilationUnitMember owner, String fieldName, HeimdallProject project, Map<String, TypeUse> substitutions) {
  for (final member in owner.fields) {
    for (final variable in member.fields.variables) {
      if (variable.name.lexeme == fieldName) {
        final type = member.fields.type;
        if (type != null) {
          return TypeUse.fromAnnotation(type, owner).substitute(substitutions);
        }
        return _initializerType(variable.initializer, owner, project, substitutions);
      }
    }
  }
  return null;
}

TypeUse? _initializerType(Expression? initializer, CompilationUnitMember source, HeimdallProject project, Map<String, TypeUse> substitutions) {
  final resolved = initializer?.staticType;
  if (resolved != null && substitutions.isEmpty) {
    return TypeUse.parse(resolved.getDisplayString(), source);
  }
  switch (initializer) {
    case ParenthesizedExpression(:final expression):
      return _initializerType(expression, source, project, substitutions);
    case AsExpression(:final type):
      return TypeUse.fromAnnotation(type, source).substitute(substitutions);
    case InstanceCreationExpression(:final constructorName):
      return TypeUse.fromAnnotation(constructorName.type, source).substitute(substitutions);
    case MethodInvocation(:final target, :final methodName, :final typeArguments):
      final targetName = target.qualifiedName;
      if (target != null && targetName == null) {
        return null;
      }
      final reference = targetName == null ? methodName.name : '$targetName.${methodName.name}';
      final arguments = [
        for (final type in typeArguments?.arguments ?? <TypeAnnotation>[]) TypeUse.fromAnnotation(type, source).substitute(substitutions),
      ];
      final declaration = source.declarationNamed(project, reference);
      if (!initializer.hasValueReceiver(reference, project) &&
          (declaration is ExtensionTypeDeclaration ||
              declaration is ClassDeclaration &&
                  (declaration.constructors.isEmpty || declaration.constructors.any((constructor) => constructor.name == null)))) {
        return TypeUse(reference, arguments, false, source);
      }
      if (targetName != null && !initializer.hasValueReceiver(targetName, project)) {
        final owner = source.declarationNamed(project, targetName);
        if (owner != null && owner.constructors.any((constructor) => constructor.name?.lexeme == methodName.name)) {
          return TypeUse(targetName, arguments, false, source);
        }
      }
      return null;
    case IntegerLiteral():
      return TypeUse('int', const [], false, source);
    case DoubleLiteral():
      return TypeUse('double', const [], false, source);
    case StringLiteral():
      return TypeUse('String', const [], false, source);
    case BooleanLiteral():
      return TypeUse('bool', const [], false, source);
    case NullLiteral():
      return TypeUse('Null', const [], false, source);
    default:
      return null;
  }
}

TypeUse? _superParameterType(
  ClassMember member,
  HeimdallProject project,
  String parameterName,
  Set<(CompilationUnitMember, String, String)> visited,
  Map<String, TypeUse> substitutions,
) {
  final owner = member.owner;
  if (owner is! ClassDeclaration || member is! ConstructorDeclaration) {
    return null;
  }

  final superclassName = switch (owner.extendsClause?.superclass) {
    final NamedType type => type.referenceName,
    null => null,
  };
  if (superclassName == null) {
    return null;
  }

  final superclass = owner.declarationNamed(project, superclassName);
  if (superclass == null) {
    return null;
  }

  final constructorName = _superConstructorName(member);
  final targetConstructor = _constructorNamed(superclass, constructorName);
  if (targetConstructor == null) {
    return null;
  }

  final key = (superclass, constructorName, parameterName);
  if (!visited.add(key)) {
    return null;
  }

  final childParameter = (member as ClassMember).parameters.firstWhere((parameter) => parameter.name?.lexeme == parameterName);
  final positional = (member as ClassMember).parameters.where((parameter) => parameter is SuperFormalParameter && parameter.isPositional).toList();
  final targetPositional = (targetConstructor as ClassMember).parameters.where((parameter) => parameter.isPositional).toList();
  final position = positional.indexOf(childParameter);
  for (final parameter in (targetConstructor as ClassMember).parameters) {
    if (childParameter.isNamed
        ? parameter.name?.lexeme != parameterName
        : position < 0 || position >= targetPositional.length || !identical(parameter, targetPositional[position])) {
      continue;
    }
    final typeParameters = superclass is ClassDeclaration ? superclass.namePart.typeParameters?.typeParameters : null;
    final typeArguments = owner.extendsClause?.superclass.typeArguments?.arguments;
    final inheritedBindings = <String, TypeUse>{};
    for (var i = 0; i < (typeParameters?.length ?? 0); i++) {
      final formal = typeParameters![i];
      final argument = typeArguments != null && i < typeArguments.length ? typeArguments[i] : null;
      inheritedBindings[formal.name.lexeme] = argument != null
          ? TypeUse.fromAnnotation(argument, owner).substitute(substitutions)
          : TypeUse.fromAnnotation(formal.bound, superclass).substitute(inheritedBindings);
    }
    return _resolvedParameterType(
      parameter,
      member: targetConstructor,
      project: project,
      visited: visited,
      substitutions: inheritedBindings,
    );
  }
  return null;
}

ConstructorDeclaration? _constructorNamed(
  CompilationUnitMember declaration,
  String constructorName,
) {
  for (final constructor in declaration.constructors) {
    if ((constructor.name?.lexeme ?? '') == constructorName) {
      return constructor;
    }
  }
  return null;
}

String _superConstructorName(ConstructorDeclaration constructor) {
  for (final initializer in constructor.initializers) {
    if (initializer is SuperConstructorInvocation) {
      return initializer.constructorName?.name ?? '';
    }
  }
  return '';
}
