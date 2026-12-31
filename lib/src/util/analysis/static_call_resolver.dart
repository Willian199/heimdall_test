import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/analysis/static_argument_inference.dart';
import 'package:heimdall_test/src/util/analysis/static_return_type_resolver.dart';
import 'package:heimdall_test/src/util/analysis/type_relations.dart';
import 'package:heimdall_test/src/util/extension/parameters/list_extension.dart';
import 'package:heimdall_test/src/util/extension/static_types/compilation_unit_member_extension.dart';
import 'package:heimdall_test/src/util/extension/type_argument_list_extension.dart';
import 'package:heimdall_test/src/util/extension/type_use_extension.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

/// Resolves members, constructors and callable types in the current query.
@internal
mixin StaticCallResolver on StaticArgumentInference {
  final _activeCalls = <(String, Object)>{};

  TypeUse? variable(VariableDeclaration variable, CompilationUnitMember source, {ReferenceLibrary? library, HeimdallDeclaration? owner});

  TypeUse? methodReturn(MethodDeclaration method, CompilationUnitMember source, {ReferenceLibrary? library, HeimdallDeclaration? owner});

  TypeUse? constructorType(
    TypeUse type,
    ArgumentList arguments,
    String? name, {
    ReferenceTypeDeclaration? reference,
    ConstructorDeclaration? selected,
  }) {
    if (type.arguments.isNotEmpty) {
      return type;
    }
    final declaration = reference ?? type.referenceIn(project);

    if (declaration == null || declaration.declaredTypeParameters.isEmpty) {
      return type;
    }

    var owner = declaration;
    var context = const <String, TypeUse>{};
    if (declaration.declaration is GenericTypeAlias) {
      // Keep the alias binders free until the target constructor has supplied
      // constraints, even when the alias reorders or nests its arguments.
      final template = TypeUse(
        name: type.name,
        arguments: [
          for (final formal in declaration.declaredTypeParameters)
            TypeUse.forParameter(parameter: formal, source: declaration.declaration, library: declaration.library),
        ],
        source: type.source,
        library: type.library,
      );
      final expanded = TypeRelations.resolveRelationshipType(template, project, initialLookup: (reference: declaration));
      if (expanded?.reference == null) {
        return null;
      }
      owner = expanded!.reference!;
      context = TypeAssignability.bindingsFor(expanded.type, owner);
    }
    final constructor = selected ?? owner.constructors.where((candidate) => candidate.name?.lexeme == name).firstOrNull;
    final constraints = ArgumentConstraints(hierarchy, declaration.declaredTypeParameters);

    if (constructor != null) {
      final parameters = constructor.parameters.parameters;
      final inputs = parameters.argumentsForInference(arguments);
      for (final (index, input) in inputs) {
        final declared = parameter(parameters[index], owner.declaration, member: constructor, library: owner.library, owner: owner.model);
        if (declared != null) {
          inferArgument(
            declared.substitute(substitutions: context),
            input,
            type.source,
            constraints,
            actualLibrary: type.library,
          );
        }
      }
    }

    late final defaults = TypeAssignability.bindingsFor(type, declaration);
    return TypeUse(
      name: type.name,
      arguments: [
        for (final (index, parameter) in declaration.declaredTypeParameters.indexed)
          constraints.solutionAt(index) ?? defaults[parameter.name.lexeme]!,
      ],
      nullable: type.nullable,
      source: type.source,
      library: type.library,
    );
  }

  TypeUse? memberType(
    TypeUse receiver,
    String name, {
    CompilationUnitMember? invocationSource,
    ReferenceLibrary? invocationLibrary,
    bool staticOnly = false,
    int? operatorArity,
    ReferenceTypeDeclaration? receiverReference,
    Set<ReferenceTypeDeclaration>? visiting,
    ArgumentList? arguments,
    TypeArgumentList? typeArguments,
  }) {
    final caller = invocationSource ?? receiver.source;
    final callerLibrary = invocationSource == null ? receiver.library : invocationLibrary;

    if (receiver.name == 'dynamic') {
      // Members declared on Object keep their signatures on dynamic receivers.
      final object = caller.sdkType('Object', project, library: callerLibrary);
      final declaration = object.referenceIn(project);
      if (declaration != null && declaration.library?.uri == 'dart:core' && declaration.instanceMemberNames.contains(name)) {
        return memberType(
          object,
          name,
          arguments: arguments,
          typeArguments: typeArguments,
          invocationSource: caller,
          invocationLibrary: callerLibrary,
          receiverReference: declaration,
        );
      }
      // A new dynamic access can return null even when the receiver cannot.
      return TypeUse(name: 'dynamic', source: caller, library: callerLibrary);
    }

    final resolved = TypeRelations.resolveMemberReceiver(receiver, project, reference: receiverReference);
    if (resolved == null) {
      return null;
    }
    final expandedReceiver = resolved.type;

    if (expandedReceiver.function != null && name == 'call') {
      return arguments == null ? expandedReceiver : invokeType(expandedReceiver, arguments, typeArguments, caller, library: callerLibrary);
    }

    if (expandedReceiver.recordShape != null) {
      return expandedReceiver.recordComponent(name);
    }

    final reference = resolved.reference;

    if (reference == null) {
      return null;
    }

    final declaration = reference.declaration;
    final active = visiting ?? <ReferenceTypeDeclaration>{};

    if (!active.add(reference)) {
      return null;
    }

    try {
      final bindings = TypeAssignability.bindingsFor(expandedReceiver, reference);

      for (final field in reference.fields.where((field) => !staticOnly || field.isStatic)) {
        final variable = field.fields.variables.where((variable) => variable.name.lexeme == name).firstOrNull;

        if (variable != null) {
          final type = this.variable(variable, declaration, library: reference.library, owner: reference.model)?.substitute(substitutions: bindings);
          return arguments == null ? type : invokeType(type, arguments, typeArguments, caller, library: callerLibrary);
        }
      }

      bool matchesMethod(MethodDeclaration method) =>
          method.name.lexeme == name &&
          !method.isSetter &&
          (!staticOnly || method.isStatic) &&
          (operatorArity == null || method.isOperator && method.parameters?.parameters.length == operatorArity);

      for (final method in reference.methods.where(matchesMethod)) {
        if (method.isGetter || arguments == null && method.isOperator) {
          final type = methodReturn(method, declaration, library: reference.library, owner: reference.model)?.substitute(substitutions: bindings);
          return arguments == null ? type : invokeType(type, arguments, typeArguments, caller, library: callerLibrary);
        }

        final type = functionType(method, declaration, library: reference.library, owner: reference.model)?.substitute(substitutions: bindings);
        return arguments == null ? type : invokeType(type, arguments, typeArguments, caller, library: callerLibrary);
      }

      if (!staticOnly) {
        for (final parent in reference.memberLookupParentTypes) {
          final type = TypeRelations.parentType(parent, reference, project)?.substitute(substitutions: bindings);
          if (type == null) {
            continue;
          }
          final result = memberType(
            type,
            name,
            invocationSource: invocationSource,
            invocationLibrary: invocationLibrary,
            visiting: active,
            operatorArity: operatorArity,
            arguments: arguments,
            typeArguments: typeArguments,
          );

          if (result != null) {
            return result;
          }
        }
      }

      if (!staticOnly && visiting == null && callerLibrary == null) {
        final matches = [
          for (final extension in project.referenceTypes.extensionsFor(caller, name).toSet())
            if (extension.methods.any((method) => !method.isStatic && matchesMethod(method)))
              if (TypeAssignability.extensionMatch(
                    extension.declaration as ExtensionDeclaration,
                    expandedReceiver,
                    project,
                    library: extension.library,
                  )
                  case final match?)
                (owner: extension, applicability: match.match, bindings: match.bindings),
        ];

        final selected = matches
            .where((candidate) => !matches.any((other) => other.applicability.isMoreSpecificThan(candidate.applicability)))
            .singleOrNull;

        if (selected != null) {
          final owner = selected.owner;
          final method = owner.methods.firstWhere((m) => !m.isStatic && matchesMethod(m));

          final signature = method.isGetter || method.isOperator
              ? methodReturn(method, owner.declaration, library: owner.library, owner: owner.model)
              : functionType(method, owner.declaration, library: owner.library, owner: owner.model);

          final type = signature?.substitute(substitutions: selected.bindings);

          return arguments == null ? type : invokeType(type, arguments, typeArguments, caller);
        }
      }
      return null;
    } finally {
      active.remove(reference);
    }
  }

  TypeUse? invokeType(
    TypeUse? receiver,
    ArgumentList arguments,
    TypeArgumentList? typeArguments,
    CompilationUnitMember source, {
    ReferenceLibrary? library,
  }) {
    if (receiver == null) {
      return null;
    }

    final type = receiver.expandedIn(project);

    if (type.name == 'dynamic') {
      return TypeUse(name: 'dynamic', source: source, library: library);
    }

    final key = (type.comparisonKey, library?.syntaxIdentity(arguments) ?? arguments);

    if (!_activeCalls.add(key)) {
      return null;
    }

    try {
      final signature = type.function;

      if (signature == null) {
        return memberType(type, 'call', arguments: arguments, typeArguments: typeArguments, invocationSource: source, invocationLibrary: library);
      }
      if (signature.binders.isEmpty && type.bindings.isEmpty) {
        return signature.returnType;
      }

      final formals = [
        for (final binder in signature.binders)
          if (binder.declaration != null) binder.declaration!,
      ];
      final explicit = typeArguments.scopedTypes(source, library: library);
      final context = {...type.bindings};

      for (var i = 0; i < formals.length; i++) {
        context.remove(formals[i].name.lexeme);

        if (i < explicit.length) {
          context[formals[i].name.lexeme] = explicit[i];
        }
      }

      if (explicit.length < formals.length) {
        final unbound = formals.skip(explicit.length).toSet();
        final needed = signature.returnType.referencedParameters.where(unbound.contains).toSet();
        if (needed.isNotEmpty) {
          final parameters = signature.parameters?.parameters ?? const <FormalParameter>[];
          var inputs = parameters.argumentsForInference(arguments);
          if (needed.length < unbound.length) {
            inputs = inputs.toList();
            includeInferenceDependencies(needed, unbound, [
              for (final (index, input) in inputs)
                if (input is FunctionExpression) signature.inputs[index].type,
            ]);
          }
          final constraints = ArgumentConstraints(hierarchy, needed);
          for (final (index, input) in inputs) {
            inferArgument(signature.inputs[index].type, input, source, constraints, context: context, actualLibrary: library);
          }
          constraints.applyTo(context);
          context.addAll(
            TypeAssignability.instantiateParameters(formals.where(needed.contains).toList(), context, type.source, library: type.library),
          );
        }
      }
      return context.isEmpty ? signature.returnType : signature.returnType.instantiateReturn(formals.toSet(), context);
    } finally {
      _activeCalls.remove(key);
    }
  }

  TypeUse? functionType(
    AstNode node,
    CompilationUnitMember source, {
    ReferenceLibrary? library,
    HeimdallDeclaration? owner,
  }) {
    final FormalParameterList? parameters;
    final TypeParameterList? typeParameters;
    final TypeUse? returns;

    switch (node) {
      case MethodDeclaration():
        parameters = node.parameters;
        typeParameters = node.typeParameters;
        returns = methodReturn(node, source, library: library, owner: owner);

      case FunctionDeclaration():
        parameters = node.functionExpression.parameters;
        typeParameters = node.functionExpression.typeParameters;
        final isInferredLocal = node.returnType == null && node.parent is! CompilationUnit;
        returns = isInferredLocal
            ? StaticReturnTypeResolver(this).resolve(node.functionExpression.body, source, library: library)
            : TypeUse.fromAnnotation(annotation: node.returnType, source: source, library: library);

      default:
        return null;
    }

    if (returns == null) {
      return null;
    }

    return callableType(
      returns,
      parameters,
      source,
      member: node is ClassMember ? node : null,
      owner: owner,
      library: library,
      typeParameters: typeParameters,
    );
  }

  TypeUse? callableType(
    TypeUse returns,
    FormalParameterList? parameters,
    CompilationUnitMember source, {
    ClassMember? member,
    HeimdallDeclaration? owner,
    ReferenceLibrary? library,
    TypeParameterList? typeParameters,
  }) {
    final inputs = <TypeUse>[];
    for (final formal in parameters?.parameters ?? <FormalParameter>[]) {
      final type = parameter(formal, source, member: member, library: library, owner: owner);

      if (type == null) {
        return null;
      }

      inputs.add(type);
    }
    return TypeUse.callable(
      returns: returns,
      parameters: parameters,
      source: source,
      parameterTypes: inputs,
      typeParameters: typeParameters,
      library: library,
    );
  }
}
