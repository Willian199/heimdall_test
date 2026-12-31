import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/library/signatures/inherited_signature_inference.dart';
import 'package:heimdall_test/src/library/signatures/sdk_value.dart';
import 'package:heimdall_test/src/library/signatures/signature_collection_inference.dart';
import 'package:heimdall_test/src/library/signatures/signature_type_inference.dart';
import 'package:heimdall_test/src/util/analysis/static_type_evaluation.dart';
import 'package:heimdall_test/src/util/extension/parameters/list_extension.dart';
import 'package:heimdall_test/src/util/extension/type_use_extension.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

// A missing binding is also meaningful: the identifier may be an import prefix.
typedef _Receiver = ({AstNode? binding, SignatureTypeReference? writtenType});

/// Resolves dynamic exposure in expressions and public member signatures.
@internal
final class RawGenericTypeResolver extends SignatureTypeInference with InheritedSignatureInference, SignatureCollectionInference {
  RawGenericTypeResolver(super.project, super.subject, super.ignoredTypeKeys, super.externalGenericTypeNames)
    : _types = StaticTypeEvaluation(project, subject: subject);

  final StaticTypeEvaluation _types;

  final Set<AstNode> _expressionActive = {};
  final Set<ReferenceTypeDeclaration> _activeDefaults = {};
  final Set<AstNode> _typeActive = {};
  final Set<({CompilationUnitMember declaration, String name, bool call, MethodInvocation? invocation})> _memberActive = {};

  DynamicStatus variableStatus(VariableDeclaration variable, CompilationUnitMember origin) {
    if (!activeDeclarations.add(variable)) {
      return DynamicStatus.unknown;
    }

    try {
      final list = variable.parent;

      if (list is VariableDeclarationList && list.type != null) {
        return typeStatus(list.type, origin);
      }

      return variable.initializer == null ? DynamicStatus.dynamicType : expressionStatus(variable.initializer!, origin);
    } finally {
      activeDeclarations.remove(variable);
    }
  }

  @override
  DynamicStatus expressionStatus(Expression expression, CompilationUnitMember origin) => _guardedStatus(expression, origin);

  DynamicStatus _guardedStatus(Expression expression, CompilationUnitMember origin, {_Receiver? receiver}) {
    if (!_expressionActive.add(expression)) {
      return DynamicStatus.unknown;
    }

    try {
      return _expressionStatus(expression, origin, receiver: receiver);
    } finally {
      _expressionActive.remove(expression);
    }
  }

  DynamicStatus _expressionStatus(Expression expression, CompilationUnitMember origin, {_Receiver? receiver}) {
    // Nullability removal affects the outer type, never function components,
    // collection elements or record fields.
    if (nonNullableTypes && (expression is TypedLiteral || expression is RecordLiteral || expression is FunctionExpression)) {
      return withNonNullableTypes(false, () => _expressionStatus(expression, origin));
    }

    if (expression is ParenthesizedExpression) {
      return expressionStatus(expression.expression, origin);
    }

    if (expression is AwaitExpression) {
      return expressionStatus(expression.expression, origin);
    }

    if (expression is PostfixExpression && expression.operator.lexeme == '!') {
      return expressionStatus(expression.operand, origin);
    }

    if (expression is PostfixExpression) {
      return expressionStatus(expression.operand, origin);
    }

    if (expression is PrefixExpression) {
      if (expression.operator.lexeme == '!') {
        return DynamicStatus.known;
      }

      return _operatorStatus(expression.operand, expression.operator.lexeme, origin);
    }

    if (expression is BinaryExpression) {
      if (const {'==', '!=', '&&', '||'}.contains(expression.operator.lexeme)) {
        return DynamicStatus.known;
      }

      if (expression.operator.lexeme == '??') {
        return combineStatuses([expressionStatus(expression.leftOperand, origin), expressionStatus(expression.rightOperand, origin)]);
      }

      return _operatorStatus(expression.leftOperand, expression.operator.lexeme, origin);
    }

    if (expression is AssignmentExpression) {
      return expression.operator.lexeme == '='
          ? expressionStatus(expression.rightHandSide, origin)
          : _operatorStatus(expression.leftHandSide, expression.operator.lexeme.replaceAll('=', ''), origin);
    }

    if (expression is CascadeExpression) {
      return expressionStatus(expression.target, origin);
    }

    if (expression is AsExpression) {
      return typeStatus(expression.type, origin);
    }

    if (expression is MethodInvocation) {
      return _invocationStatus(expression, origin);
    }

    if (expression is FunctionExpressionInvocation) {
      return _callValue(expression.function, origin);
    }

    if (expression is PropertyAccess) {
      final target = expression.realTarget;

      return _memberStatus(target, expression.propertyName.name, origin);
    }

    if (expression is PrefixedIdentifier) {
      return _memberStatus(expression.prefix, expression.identifier.name, origin);
    }

    if (expression is IndexExpression) {
      return _resolvedStatus(_types.expression(expression, origin));
    }

    if (expression is ListLiteral || expression is SetOrMapLiteral) {
      final type = _types.expression(expression, origin);
      if (type != null) {
        final result = _resolvedStatus(type);
        if (result != DynamicStatus.unknown) {
          return result;
        }
      }
      // Preserve local signature bindings when the expression is incomplete.
      final literal = expression as TypedLiteral;
      final arguments = literal.typeArguments;
      if (arguments != null) {
        return combineStatuses(arguments.arguments.map((argument) => typeStatus(argument, origin)));
      }
      final elements = expression is ListLiteral ? expression.elements : (expression as SetOrMapLiteral).elements;
      return elements.isEmpty ? implicitDynamicStatus : combineStatuses(elements.map((element) => elementStatus(element, origin)));
    }

    if (expression is RecordLiteral) {
      return combineStatuses(expression.fields.map((field) => expressionStatus(field.fieldExpression, origin)));
    }

    if (expression is InstanceCreationExpression) {
      final resolved = _types.expression(expression, origin);
      if (resolved?.referenceIn(project)?.library != null) {
        return _resolvedStatus(resolved);
      }

      if (expression.constructorName.type.typeArguments == null) {
        final type = expression.constructorName.type;
        final declaration = localDeclaration(origin, type.name.lexeme, prefix: type.importPrefix?.name.lexeme);

        if (declaration != null) {
          return constructorStatus(declaration, expression.constructorName.name?.name, expression.argumentList, origin);
        }
      }

      // Constructor inference can supply omitted arguments. Do not treat the
      // constructor name alone as proof of implicit dynamic.
      return expression.constructorName.type.typeArguments == null ? DynamicStatus.unknown : typeStatus(expression.constructorName.type, origin);
    }

    if (expression is FunctionExpression) {
      return combineStatuses([
        for (final parameter in expression.parameters?.parameters ?? <FormalParameter>[]) parameterStatus(parameter, origin),
        bodyStatus(expression.body, origin),
      ]);
    }

    if (expression is ConditionalExpression) {
      return combineStatuses([expressionStatus(expression.thenExpression, origin), expressionStatus(expression.elseExpression, origin)]);
    }

    if (expression is SwitchExpression) {
      return combineStatuses(expression.cases.map((branch) => expressionStatus(branch.expression, origin)));
    }

    if (expression is SimpleIdentifier) {
      final value = receiver == null ? valueLookup.lookup(expression.name, expression, origin) : receiver.binding;

      if (value != null) {
        return _valueStatus(value, origin);
      }

      return DynamicStatus.unknown;
    }

    if (expression is Literal) {
      return DynamicStatus.known;
    }

    return DynamicStatus.unknown;
  }

  DynamicStatus _valueStatus(AstNode value, CompilationUnitMember origin) {
    final owner = ownerOf(value, origin);

    if (value is TypeAnnotation) {
      return typeStatus(value, owner);
    }

    if (value is CatchClauseParameter) {
      final clause = value.parent;

      return clause is CatchClause && identical(clause.exceptionParameter, value) ? implicitDynamicStatus : DynamicStatus.known;
    }

    if (value is DeclaredVariablePattern) {
      return _patternVariableStatus(value, owner);
    }

    if (value is Expression) {
      return expressionStatus(value, owner);
    }

    if (value is VariableDeclaration) {
      return variableStatus(value, owner);
    }

    if (value is FormalParameter) {
      ClassMember? member;

      for (var node = value.parent; node != null; node = node.parent) {
        if (node is ClassMember) {
          member = node;
          break;
        }
      }

      return parameterStatus(value, owner, member: member);
    }

    if (value is MethodDeclaration) {
      return combineStatuses([
        methodReturnStatus(value, owner),
        if (!value.isGetter)
          for (final parameter in value.parameters?.parameters ?? <FormalParameter>[]) parameterStatus(parameter, owner),
      ]);
    }

    if (value is FunctionDeclaration) {
      return combineStatuses([
        functionReturnStatus(value, owner),
        for (final parameter in value.functionExpression.parameters?.parameters ?? <FormalParameter>[]) parameterStatus(parameter, owner),
      ]);
    }

    return DynamicStatus.unknown;
  }

  DynamicStatus functionReturnStatus(FunctionDeclaration function, CompilationUnitMember origin) {
    if (function.returnType != null) {
      return typeStatus(function.returnType, origin);
    }

    if (function.isSetter) {
      return DynamicStatus.known;
    }

    return function.parent is CompilationUnit ? implicitDynamicStatus : bodyStatus(function.functionExpression.body, origin);
  }

  DynamicStatus _callValue(Expression expression, CompilationUnitMember origin, {AstNode? binding}) {
    if (expression is ParenthesizedExpression) {
      return _callValue(expression.expression, origin);
    }

    if (expression is FunctionExpression) {
      return bodyStatus(expression.body, origin);
    }

    final receiver = _receiver(expression, origin, binding: binding);
    final type = receiver.writtenType;

    if (type != null) {
      final result = _functionTypeReturn(type.type, type.origin, {});

      if (result != null) {
        return result;
      }

      if (type.type is GenericFunctionType) {
        return typeStatus((type.type as GenericFunctionType).returnType, type.origin);
      }

      if (type.type is NamedType && (type.type as NamedType).name.lexeme == 'dynamic') {
        return DynamicStatus.dynamicType;
      }
    }

    if (expression is SimpleIdentifier) {
      final value = receiver.binding;

      if (value is FunctionDeclaration) {
        return functionReturnStatus(value, ownerOf(value, origin));
      }

      if (value is MethodDeclaration) {
        return methodReturnStatus(value, ownerOf(value, origin));
      }

      if (value is VariableDeclaration && value.initializer != null && value.initializer is FunctionExpression) {
        return bodyStatus((value.initializer! as FunctionExpression).body, ownerOf(value, origin));
      }
    }

    return _memberStatus(expression, 'call', origin, call: true, receiver: receiver);
  }

  DynamicStatus _invocationStatus(MethodInvocation invocation, CompilationUnitMember origin) {
    final target = invocation.realTarget;
    final name = invocation.methodName.name;
    final value = _invocationBinding(invocation, origin);
    if (value == null && (target == null || target is Identifier)) {
      final resolved = _types.expression(invocation, origin);
      if (resolved?.referenceIn(project)?.library != null) {
        return _resolvedStatus(resolved);
      }
    }

    if (target == null) {
      if (value is FunctionDeclaration) {
        return withCallBindings(
          value,
          invocation.typeArguments,
          value.functionExpression.parameters,
          invocation.argumentList,
          origin,
          () => functionReturnStatus(value, ownerOf(value, origin)),
        );
      }

      if (value is MethodDeclaration) {
        return withCallBindings(
          value,
          invocation.typeArguments,
          value.parameters,
          invocation.argumentList,
          origin,
          () => methodReturnStatus(value, ownerOf(value, origin)),
        );
      }

      if (value != null) {
        return _callValue(invocation.methodName, origin, binding: value);
      }

      final declaration = localDeclaration(origin, name);

      if (declaration != null) {
        return constructorStatus(declaration, null, invocation.argumentList, origin, types: invocation.typeArguments);
      }

      return DynamicStatus.unknown;
    }

    if (target is SimpleIdentifier && value == null) {
      final importedType = localDeclaration(origin, name, prefix: target.name);

      if (importedType != null) {
        return constructorStatus(importedType, null, invocation.argumentList, origin, types: invocation.typeArguments);
      }

      final model = localType(origin, target.name);

      if (model != null) {
        final node = model.node;

        if (node is GenericTypeAlias) {
          return withBindings(
            model,
            invocation.typeArguments?.arguments,
            origin,
            () => typeStatus(node.type, node),
          );
        }

        if (node is! TypeAlias) {
          final constructor = model.constructors.where((candidate) => (candidate.name?.lexeme ?? 'new') == name).firstOrNull;

          if (constructor != null) {
            return constructorStatus(
              model,
              constructor.name?.lexeme,
              invocation.argumentList,
              origin,
              types: invocation.typeArguments,
              constructor: constructor,
            );
          }

          return _declaredMemberStatus(model, name, call: true, invocation: invocation);
        }
      }
    }

    return _memberStatus(
      target,
      name,
      origin,
      call: true,
      invocation: invocation,
      receiver: target is SimpleIdentifier ? _boundReceiver(target, origin, value) : null,
    );
  }

  SignatureTypeReference? _expressionType(Expression expression, CompilationUnitMember origin) => _receiver(expression, origin).writtenType;

  _Receiver _receiver(Expression expression, CompilationUnitMember origin, {AstNode? binding}) {
    final value = binding ?? (expression is SimpleIdentifier ? valueLookup.lookup(expression.name, expression, origin) : null);
    return _boundReceiver(expression, origin, value);
  }

  _Receiver _boundReceiver(Expression expression, CompilationUnitMember origin, AstNode? binding) =>
      (binding: binding, writtenType: _writtenType(expression, origin, binding));

  SignatureTypeReference? _writtenType(Expression expression, CompilationUnitMember origin, AstNode? binding) {
    if (!_typeActive.add(expression)) {
      return null;
    }

    try {
      if (expression is ParenthesizedExpression) {
        return _expressionType(expression.expression, origin);
      }

      if (expression is AsExpression) {
        return (type: expression.type, origin: origin);
      }

      if (expression is InstanceCreationExpression) {
        return (type: expression.constructorName.type, origin: origin);
      }

      if (expression is MethodInvocation && expression.target == null) {
        final value = valueLookup.lookup(expression.methodName.name, expression, origin);

        if (value is FunctionDeclaration && value.returnType != null) {
          return (type: value.returnType!, origin: ownerOf(value, origin));
        }

        if (value is MethodDeclaration && value.returnType != null) {
          return (type: value.returnType!, origin: ownerOf(value, origin));
        }

        return null;
      }

      final value = binding;
      if (value is VariableDeclaration) {
        final list = value.parent;
        final owner = ownerOf(value, origin);

        if (list is VariableDeclarationList && list.type != null) {
          return (type: list.type!, origin: owner);
        }

        if (value.initializer != null) {
          return _expressionType(value.initializer!, owner);
        }
      }

      if (value is FormalParameter) {
        final type = value.type;

        if (type != null) {
          return (type: type, origin: ownerOf(value, origin));
        }
      }

      return null;
    } finally {
      _typeActive.remove(expression);
    }
  }

  AstNode? _invocationBinding(MethodInvocation invocation, CompilationUnitMember origin) {
    final identifier = switch (invocation.realTarget) {
      null => invocation.methodName,
      final SimpleIdentifier target => target,
      final PrefixedIdentifier target => target.prefix,
      _ => null,
    };
    return identifier == null ? null : valueLookup.lookup(identifier.name, invocation, origin);
  }

  DynamicStatus _operatorStatus(Expression target, String operator, CompilationUnitMember origin) {
    final result = _memberStatus(target, operator, origin, call: true);

    if (result != DynamicStatus.unknown) {
      return result;
    }

    return expressionStatus(target, origin);
  }

  DynamicStatus _patternVariableStatus(DeclaredVariablePattern pattern, CompilationUnitMember origin) {
    if (pattern.type != null) {
      return typeStatus(pattern.type, origin);
    }

    final declaration = pattern.thisOrAncestorOfType<PatternVariableDeclaration>();

    if (declaration == null) {
      return DynamicStatus.unknown;
    }

    final parent = pattern.parent;

    if (parent is PatternField && parent.parent is RecordPattern) {
      final record = parent.parent! as RecordPattern;
      final positional = record.fields.where((field) => field.name == null).toList();
      final name = parent.name == null ? '\$${positional.indexOf(parent) + 1}' : parent.name!.name?.lexeme ?? pattern.name.lexeme;
      final component = _recordComponent(declaration.expression, name, origin);

      if (component is TypeAnnotation) {
        return typeStatus(component, origin);
      }

      if (component is Expression) {
        return expressionStatus(component, origin);
      }
    }

    return expressionStatus(declaration.expression, origin);
  }

  DynamicStatus? _functionTypeReturn(TypeAnnotation type, CompilationUnitMember origin, Set<GenericTypeAlias> active) {
    if (type is GenericFunctionType) {
      return typeStatus(type.returnType, origin);
    }

    if (type is! NamedType) {
      return null;
    }

    final model = localType(origin, type.name.lexeme, prefix: type.importPrefix?.name.lexeme);
    final alias = model?.node;

    if (model == null || alias is! GenericTypeAlias || !active.add(alias)) {
      return null;
    }

    try {
      DynamicStatus? result;
      withBindings(model, type.typeArguments?.arguments, origin, () {
        result = _functionTypeReturn(alias.type, alias, active);
        return result ?? DynamicStatus.unknown;
      });
      return result;
    } finally {
      active.remove(alias);
    }
  }

  AstNode? _recordComponent(Expression target, String name, CompilationUnitMember origin, {_Receiver? receiver}) {
    if (target is ParenthesizedExpression) {
      return _recordComponent(target.expression, name, origin);
    }

    final position = name.startsWith(r'$') ? int.tryParse(name.substring(1)) : null;

    if (target is RecordLiteral) {
      if (position != null) {
        final fields = target.fields.whereType<Expression>().toList();

        return position > 0 && position <= fields.length ? fields[position - 1] : null;
      }

      return target.fields.whereType<RecordLiteralNamedField>().where((field) => field.name.lexeme == name).firstOrNull?.fieldExpression;
    }

    final input = receiver ?? _receiver(target, origin);
    final type = input.writtenType?.type;

    if (type is RecordTypeAnnotation) {
      if (position != null) {
        return position > 0 && position <= type.positionalFields.length ? type.positionalFields[position - 1].type : null;
      }

      return type.namedFields?.fields.where((field) => field.name.lexeme == name).firstOrNull?.type;
    }

    if (target is SimpleIdentifier) {
      final value = input.binding;

      if (value is VariableDeclaration && value.initializer != null && activeDeclarations.add(value)) {
        try {
          return _recordComponent(value.initializer!, name, ownerOf(value, origin));
        } finally {
          activeDeclarations.remove(value);
        }
      }
    }

    return null;
  }

  bool _mayConstructType(MethodInvocation invocation, CompilationUnitMember origin) {
    final identifier = switch (invocation.target) {
      null => invocation.methodName,
      final SimpleIdentifier prefix => prefix,
      _ => null,
    };

    return identifier != null && valueLookup.lookup(identifier.name, invocation, origin) == null;
  }

  DynamicStatus _memberStatus(
    Expression target,
    String name,
    CompilationUnitMember origin, {
    bool call = false,
    MethodInvocation? invocation,
    _Receiver? receiver,
  }) {
    if (target is ParenthesizedExpression) {
      return _memberStatus(target.expression, name, origin, call: call, invocation: invocation);
    }

    if (target is CascadeExpression) {
      return _memberStatus(target.target, name, origin, call: call, invocation: invocation);
    }

    final input = receiver ?? _receiver(target, origin);
    final record = _recordComponent(target, name, origin, receiver: input);

    if (record != null) {
      return record is TypeAnnotation ? typeStatus(record, origin) : expressionStatus(record as Expression, origin);
    }

    if (target is SimpleIdentifier && input.binding == null) {
      final declaration = localDeclaration(origin, target.name);

      if (declaration != null) {
        return _declaredMemberStatus(declaration, name, call: call, invocation: invocation);
      }

      final value = valueLookup.importedValue(name, project.unitOf(origin), prefix: target.name);

      if (value is FunctionDeclaration && call && invocation != null) {
        return withCallBindings(
          value,
          invocation.typeArguments,
          value.functionExpression.parameters,
          invocation.argumentList,
          origin,
          () => functionReturnStatus(value, ownerOf(value, origin)),
        );
      }

      if (value != null && !call) {
        return _valueStatus(value, origin);
      }
    }

    final receiverType = _types.expression(target, origin);
    // Local overrides and mixins can acquire their signature from multiple
    // conditional branches. Keep those bindings before consulting the hierarchy.
    if (receiverType == null ||
        receiverType.name != 'dynamic' && receiverType.recordShape == null && _types.resolveType(receiverType).reference?.library == null) {
      final local = _localMemberStatus(target, name, origin, input, call: call, invocation: invocation);
      if (local != DynamicStatus.unknown || receiverType == null) {
        return local;
      }
    }

    final result = _types.memberType(
      receiverType,
      name,
      arguments: invocation?.argumentList,
      typeArguments: invocation?.typeArguments,
      invocationSource: origin,
    );
    return _resolvedStatus(result);
  }

  DynamicStatus _localMemberStatus(
    Expression target,
    String name,
    CompilationUnitMember origin,
    _Receiver input, {
    required bool call,
    MethodInvocation? invocation,
  }) {
    final reference = input.writtenType;
    final targetType = reference?.type;
    final mayBeDynamic = targetType == null || (targetType is NamedType && targetType.name.lexeme == 'dynamic');

    if (mayBeDynamic && _guardedStatus(target, origin, receiver: input) == DynamicStatus.dynamicType) {
      return DynamicStatus.dynamicType;
    }

    if (target is ThisExpression) {
      return _declaredMemberStatus(valueLookup.modelOf(origin), name, call: call, invocation: invocation);
    }

    if (reference == null) {
      if (target is MethodInvocation && _mayConstructType(target, origin)) {
        final prefix = (target.target as SimpleIdentifier?)?.name;
        final model = localDeclaration(origin, target.methodName.name, prefix: prefix);

        if (model != null) {
          final constructor = model.constructors.where((constructor) => constructor.name == null).firstOrNull;
          return withCallBindings(
            model.node,
            target.typeArguments,
            constructor?.parameters,
            target.argumentList,
            origin,
            () => _declaredMemberStatus(model, name, call: call, invocation: invocation),
            declarationModel: model,
          );
        }
      }

      if (target is SimpleIdentifier) {
        final value = input.binding;

        if (value is VariableDeclaration && value.initializer != null && activeDeclarations.add(value)) {
          try {
            return _memberStatus(value.initializer!, name, ownerOf(value, origin), call: call, invocation: invocation);
          } finally {
            activeDeclarations.remove(value);
          }
        }
      }

      return DynamicStatus.unknown;
    }

    if (reference.type is! NamedType) {
      return DynamicStatus.unknown;
    }

    final type = reference.type as NamedType;

    if (type.name.lexeme == 'dynamic' && type.importPrefix == null) {
      return DynamicStatus.dynamicType;
    }

    return inParent(type, reference.origin, (declaration) => _declaredMemberStatus(declaration, name, call: call, invocation: invocation));
  }

  DynamicStatus _declaredMemberStatus(
    HeimdallDeclaration model,
    String name, {
    bool call = false,
    MethodInvocation? invocation,
    bool searchParents = true,
  }) {
    final declaration = model.node;

    // Nested calls may inspect another member of the same mixin while binding
    // arguments. Guard the member use rather than blocking its whole owner.
    final key = (declaration: declaration, name: name, call: call, invocation: invocation);

    if (!_memberActive.add(key)) {
      return DynamicStatus.unknown;
    }

    try {
      for (final field in model.fieldVariables) {
        if (field.name.lexeme == name) {
          if (call) {
            final list = field.parent;

            if (list is VariableDeclarationList && list.type != null) {
              return _functionTypeReturn(list.type!, declaration, {}) ?? DynamicStatus.unknown;
            }

            if (field.initializer != null) {
              return _callValue(field.initializer!, declaration);
            }

            return implicitDynamicStatus;
          }

          return variableStatus(field, declaration);
        }
      }

      for (final method in model.methods) {
        if (method.name.lexeme == name && !method.isSetter) {
          if (!call && !method.isGetter) {
            return _valueStatus(method, declaration);
          }

          if (invocation == null) {
            return methodReturnStatus(method, declaration, owner: model);
          }

          return withCallBindings(
            method,
            invocation.typeArguments,
            method.parameters,
            invocation.argumentList,
            ownerOf(invocation, declaration),
            () => methodReturnStatus(method, declaration, owner: model),
          );
        }
      }

      for (final type in searchParents ? model.memberLookupParentTypes : <NamedType>[]) {
        final status = inParent(
          type,
          declaration,
          (parent) => _declaredMemberStatus(parent, name, call: call, invocation: invocation, searchParents: type.parent is! WithClause),
        );

        if (status != DynamicStatus.unknown) {
          return status;
        }
      }

      return DynamicStatus.unknown;
    } finally {
      _memberActive.remove(key);
    }
  }

  bool _ignoredResult(TypeUse type) =>
      ignoredTypeKeys.isNotEmpty && (ignoredTypeKeys.contains(type.name) || ignoredTypeKeys.contains(signatureTypeKey(type.text)));

  DynamicStatus _resolvedStatus(TypeUse? type) {
    if (type == null) {
      return DynamicStatus.unknown;
    }

    if (_ignoredResult(type)) {
      return DynamicStatus.known;
    }
    if (type.name == 'dynamic') {
      return type.excludesNull ? DynamicStatus.known : DynamicStatus.dynamicType;
    }
    if (type.arguments.isNotEmpty) {
      return combineStatuses(type.arguments.map(_resolvedStatus));
    }

    if (type.recordShape case final shape?) {
      return combineStatuses(shape.positional.followedBy(shape.named.values).map(_resolvedStatus));
    }
    if (type.function case final signature?) {
      return combineStatuses([_resolvedStatus(signature.returnType), for (final input in signature.inputs) _resolvedStatus(input.type)]);
    }
    final syntax = type.annotation;
    if (syntax != null && type.library == null) {
      return typeStatus(syntax, type.source);
    }

    final resolved = _types.resolveType(type);
    final reference = resolved.reference;
    if (reference == null) {
      return DynamicStatus.unknown;
    }

    if (!_activeDefaults.add(reference)) {
      return DynamicStatus.unknown;
    }
    try {
      return combineStatuses(TypeAssignability.bindingsFor(resolved.type, reference).values.map(_resolvedStatus));
    } finally {
      _activeDefaults.remove(reference);
    }
  }

  DynamicStatus bodyStatus(FunctionBody body, CompilationUnitMember origin) {
    if (body is ExpressionFunctionBody) {
      return expressionStatus(body.expression, origin);
    }

    if (body is! BlockFunctionBody) {
      return DynamicStatus.unknown;
    }
    Iterable<DynamicStatus> returns(AstNode node) sync* {
      if (node is FunctionExpression || node is FunctionDeclaration) {
        return;
      }

      if (node is ReturnStatement) {
        yield node.expression == null ? DynamicStatus.known : expressionStatus(node.expression!, origin);
        return;
      }

      if (node is YieldStatement) {
        yield expressionStatus(node.expression, origin);
        return;
      }

      for (final child in node.childEntities.whereType<AstNode>()) {
        yield* returns(child);
      }
    }

    return combineStatuses(returns(body.block));
  }

  @override
  DynamicStatus methodReturnStatus(MethodDeclaration method, CompilationUnitMember origin, {HeimdallDeclaration? owner}) {
    if (method.returnType != null) {
      return typeStatus(method.returnType, origin);
    }

    if (!method.isStatic) {
      final inherited = inheritedSignature(method, null, owner ?? valueLookup.modelOf(origin));

      if (inherited != null) {
        return inherited;
      }
    }

    if (method.isSetter || method.isOperator && method.name.lexeme == '[]=') {
      return DynamicStatus.known;
    }

    return implicitDynamicStatus;
  }

  @override
  DynamicStatus parameterStatus(
    FormalParameter parameter,
    CompilationUnitMember origin, {
    ClassMember? member,
    HeimdallDeclaration? owner,
  }) {
    if (isSignatureWildcard(parameter)) {
      return DynamicStatus.known;
    }

    final suffix = parameter.functionTypedSuffix;

    if (suffix != null) {
      return combineStatuses([
        if (parameter.type == null) DynamicStatus.dynamicType else typeStatus(parameter.type, origin),
        for (final nested in suffix.formalParameters.parameters) parameterStatus(nested, origin),
      ]);
    }

    final type = parameter.type;

    if (type != null) {
      return typeStatus(type, origin);
    }

    if (!activeDeclarations.add(parameter)) {
      return DynamicStatus.unknown;
    }

    try {
      if (parameter is FieldFormalParameter) {
        for (final variable in (owner ?? valueLookup.modelOf(origin)).fieldVariables) {
          if (variable.name.lexeme == parameter.name.lexeme) {
            return variableStatus(variable, origin);
          }
        }

        return DynamicStatus.unknown;
      }

      if (parameter is SuperFormalParameter && member is ConstructorDeclaration && origin is ClassDeclaration) {
        final superclass = origin.extendsClause?.superclass;

        if (superclass == null) {
          return DynamicStatus.unknown;
        }

        return inParent(superclass, origin, (parent) {
          final invocation = member.initializers.whereType<SuperConstructorInvocation>().firstOrNull;
          final constructorName = invocation?.constructorName?.name ?? '';
          final constructor = parent.constructors.where((candidate) => (candidate.name?.lexeme ?? '') == constructorName).firstOrNull;

          if (constructor == null) {
            return DynamicStatus.unknown;
          }

          final targetParameters = constructor.parameters.parameters;
          final target = targetParameters.correspondingParameter(parameter, member.parameters.parameters);

          return target == null ? DynamicStatus.unknown : parameterStatus(target, parent.node, member: constructor, owner: parent);
        });
      }

      if (member is MethodDeclaration && !member.isStatic) {
        final inherited = inheritedSignature(member, parameter, owner ?? valueLookup.modelOf(origin));

        if (inherited != null) {
          return inherited;
        }
      }

      return DynamicStatus.dynamicType;
    } finally {
      activeDeclarations.remove(parameter);
    }
  }
}
