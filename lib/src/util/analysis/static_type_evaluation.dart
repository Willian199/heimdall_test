import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/analysis/language_types.dart';
import 'package:heimdall_test/src/util/analysis/static_argument_inference.dart';
import 'package:heimdall_test/src/util/analysis/static_call_resolver.dart';
import 'package:heimdall_test/src/util/analysis/static_literal_resolver.dart';
import 'package:heimdall_test/src/util/analysis/static_return_type_resolver.dart';
import 'package:heimdall_test/src/util/extension/parameters/list_extension.dart';
import 'package:heimdall_test/src/util/extension/static_types/compilation_unit_member_extension.dart';
import 'package:heimdall_test/src/util/extension/type_argument_list_extension.dart';
import 'package:heimdall_test/src/util/extension/type_use_extension.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

typedef _Receiver = TypeUse? Function(Expression target, {bool nullAware});

/// Best-effort static types over a single immutable imported AST snapshot.
///
/// Null means unknown, never implicit dynamic. Written types take precedence
/// over initializers. Reference reads obey the project's existing allowlist.
/// No rule options or AST nodes from other snapshots are retained here.
@internal
final class StaticTypeEvaluation with StaticArgumentInference, StaticCallResolver {
  /// Creates a resolver using the snapshot's shared namespaces and syntax.
  StaticTypeEvaluation(this.project, {HeimdallDeclaration? subject})
    : hierarchy = StaticTypeHierarchy(project),
      _values = StaticValueLookup(project, subject: subject);

  /// Snapshot whose sources and reference permissions are used.
  @override
  final HeimdallProject project;

  @override
  final StaticTypeHierarchy hierarchy;

  final StaticValueLookup _values;

  final _active = <Object>{};

  StaticLiteralResolver get _literals => StaticLiteralResolver(this);

  StaticReturnTypeResolver get _returns => StaticReturnTypeResolver(this);

  InheritedTypeResolver get _inheritedTypes => InheritedTypeResolver(project, resolveVariable: variable);

  /// The field variable's declared or inferred static type.
  TypeUse? field(HeimdallMember member) => member.variable == null ? null : variable(member.variable!, member.owner.node, owner: member.owner);

  /// Whether a known field type admits null; unknown types have no answer.
  bool? fieldIsNullable(HeimdallMember member) {
    final type = field(member);

    if (type == null) {
      return null;
    }

    return hierarchy.acceptsNull(type);
  }

  /// Resolves the type denoted by a constructor or constant annotation.
  TypeUse? annotation(Annotation annotation, CompilationUnitMember source) {
    if (annotation.arguments != null) {
      final arguments = annotation.typeArguments.scopedTypes(source);
      return TypeUse(name: annotation.name.name, arguments: arguments, source: source).expandedIn(project);
    }

    final type = expression(annotation.name, source);
    return type?.expandedIn(project);
  }

  /// The method's static return type, including inherited implicit signatures.
  TypeUse? returnType(ClassMember member, {HeimdallDeclaration? owner}) =>
      member is MethodDeclaration ? methodReturn(member, owner?.node ?? member.owner, owner: owner) : null;

  /// Resolves a variable without interpreting its initializer as a runtime type.
  @override
  TypeUse? variable(VariableDeclaration variable, CompilationUnitMember source, {ReferenceLibrary? library, HeimdallDeclaration? owner}) =>
      _guard(variable, library, () {
        final list = variable.parent;

        if (list is! VariableDeclarationList) {
          return null;
        }

        if (list.type != null) {
          return TypeUse.fromAnnotation(annotation: list.type, source: source, library: library);
        }

        if (variable.initializer != null) {
          final inferred = expression(variable.initializer!, source, library: library);
          // Dart normalizes an uncontextualized Null variable type to dynamic.
          return inferred?.name == 'Null' ? TypeUse(name: 'dynamic', source: source, library: library) : inferred;
        }

        if (list.parent is FieldDeclaration && !(list.parent! as FieldDeclaration).isStatic) {
          final inherited = _inheritedTypes.resolve(source, variable.name.lexeme, library: library, owner: owner ?? _values.ownerOf(source));

          if (inherited != null) {
            return inherited;
          }
        }

        return TypeUse(name: 'dynamic', source: source, library: library);
      });

  /// Resolves parameters of members, top-level/local functions and closures.
  @override
  TypeUse? parameter(
    FormalParameter parameter,
    CompilationUnitMember source, {
    ClassMember? member,
    ReferenceLibrary? library,
    HeimdallDeclaration? owner,
  }) {
    if (parameter.functionTypedSuffix case final suffix?) {
      return callableType(
        TypeUse.fromAnnotation(annotation: parameter.type, source: source, library: library),
        suffix.formalParameters,
        source,
        library: library,
        typeParameters: suffix.typeParameters,
      )?.withNullability(nullable: suffix.question != null);
    }

    if (parameter.type != null) {
      return TypeUse.fromAnnotation(annotation: parameter.type, source: source, library: library);
    }

    if (contextualType(parameter) case final contextual?) {
      return contextual;
    }

    if (parameter is FieldFormalParameter) {
      final model = owner ?? _values.ownerOf(source) ?? project.declarationOf(source);
      final field = model.fieldVariables.where((variable) => variable.name.lexeme == parameter.name.lexeme).firstOrNull;
      return field == null ? null : variable(field, source, library: library, owner: model);
    }

    if (parameter is SuperFormalParameter && member is ConstructorDeclaration && source is ClassDeclaration) {
      return _guard(parameter, library, () => _superParameterType(parameter, member, source, library: library));
    }

    if (member is MethodDeclaration && !member.isStatic) {
      final inherited = _inheritedTypes.resolve(
        source,
        member.name.lexeme,
        method: member,
        parameter: parameter,
        library: library,
        owner: owner ?? _values.ownerOf(source),
      );

      if (inherited != null) {
        return inherited;
      }
    }

    return TypeUse(name: 'dynamic', source: source, library: library);
  }

  TypeUse? _superParameterType(
    SuperFormalParameter parameter,
    ConstructorDeclaration member,
    ClassDeclaration source, {
    ReferenceLibrary? library,
  }) {
    final parent = source.extendsClause?.superclass;

    if (parent == null) {
      return null;
    }

    final parentType = TypeUse.fromAnnotation(annotation: parent, source: source, library: library);
    final target = parentType.referenceIn(project);

    if (target == null) {
      return null;
    }

    final constructorName = member.initializers.whereType<SuperConstructorInvocation>().firstOrNull?.constructorName?.name;
    final constructor = target.constructors.where((constructor) => constructor.name?.lexeme == constructorName).firstOrNull;

    if (constructor == null) {
      return null;
    }

    final superParameters = member.parameters.parameters.whereType<SuperFormalParameter>().toList();
    final formals = constructor.parameters.parameters;
    final inherited = formals.correspondingParameter(parameter, superParameters);

    if (inherited == null) {
      return null;
    }

    return this
        .parameter(inherited, target.declaration, member: constructor, library: target.library, owner: target.model)
        ?.substitute(substitutions: TypeAssignability.bindingsFor(parentType, target));
  }

  /// Resolves written and inherited method/getter returns using Dart defaults.
  /// Omitted returns on non-overriding methods are dynamic, not their body type.
  @override
  TypeUse? methodReturn(
    MethodDeclaration method,
    CompilationUnitMember source, {
    ReferenceLibrary? library,
    HeimdallDeclaration? owner,
  }) {
    if (method.returnType != null) {
      return TypeUse.fromAnnotation(annotation: method.returnType, source: source, library: library);
    }

    if (method.isSetter || method.isOperator && method.name.lexeme == '[]=') {
      return source.sdkType('void', project, library: library);
    }

    if (!method.isStatic) {
      final inherited = _inheritedTypes.resolve(
        source,
        method.name.lexeme,
        method: method,
        library: library,
        owner: owner ?? _values.ownerOf(source),
      );

      if (inherited != null) {
        return inherited;
      }
    }

    return TypeUse(name: 'dynamic', source: source, library: library);
  }

  /// Resolves expression types using available syntax; unsupported forms stay unknown.
  @override
  TypeUse? expression(Expression value, CompilationUnitMember source, {ReferenceLibrary? library}) {
    // Only receivers share a short circuit. Arguments and parenthesized
    // expressions enter expression() again and get an independent scope.
    var maySkipChain = false;
    TypeUse? resolve(Expression node, {bool nullAware = false}) {
      final type = _guard(node, library, () => _evaluate(node, source, library, resolve));
      if (nullAware && type != null && hierarchy.acceptsNull(type)) {
        maySkipChain = true;
        return type.withoutNull();
      }
      return type;
    }

    final type = resolve(value);
    return maySkipChain ? type?.withNullability(nullable: true) : type;
  }

  TypeUse? _evaluate(Expression value, CompilationUnitMember source, ReferenceLibrary? library, _Receiver receiver) {
    switch (value) {
      case ParenthesizedExpression(:final expression):
        return this.expression(expression, source, library: library);

      case AsExpression(:final type):
        return TypeUse.fromAnnotation(annotation: type, source: source, library: library);

      case IntegerLiteral():
        return source.sdkType('int', project, library: library);

      case DoubleLiteral():
        return source.sdkType('double', project, library: library);

      case StringLiteral():
        return source.sdkType('String', project, library: library);

      case BooleanLiteral() || IsExpression():
        return source.sdkType('bool', project, library: library);

      case NullLiteral():
        return source.sdkType('Null', project, library: library);

      case ThisExpression():
        return _selfType(source, library);

      case ThrowExpression() || RethrowExpression():
        return LanguageTypes.bottom(project, source);

      case InstanceCreationExpression(:final constructorName, :final argumentList):
        return constructorType(
          TypeUse.fromAnnotation(annotation: constructorName.type, source: source, library: library),
          argumentList,
          constructorName.name?.name,
        );

      case SimpleIdentifier(:final name):
        final found = _values.lookup(name, value, source, library: library);

        if (found != null) {
          return _valueType(found);
        }

        return memberType(_selfType(source, library), name);

      case PrefixedIdentifier():
        return _prefixedIdentifierType(value, source, library: library);

      case PropertyAccess(:final target, :final propertyName):
        if (target == null) {
          return null;
        }

        final type = receiver(target, nullAware: value.isNullAware);
        return type == null ? null : memberType(type, propertyName.name, invocationSource: source, invocationLibrary: library);

      case MethodInvocation():
        return _methodInvocationType(value, source, receiver, library: library);

      case FunctionExpressionInvocation(:final function, :final argumentList, :final typeArguments):
        return invokeType(receiver(function), argumentList, typeArguments, source, library: library);

      case AwaitExpression(:final expression):
        final type = this.expression(expression, source, library: library);
        return type == null ? null : hierarchy.awaitOnce(type);

      case PostfixExpression(:final operand, :final operator):
        final type = receiver(operand);
        if (operator.lexeme != '!' || type == null) {
          return type;
        }

        final operandType = TypeAssignability.expandAliases(type, project);
        if (operandType == null) {
          return null;
        }
        if (operandType.isSdkType(project, 'Null')) {
          return LanguageTypes.bottom(project, source);
        }
        return operandType.withoutNull();

      case PrefixExpression(:final operand, :final operator):
        if (operator.lexeme == '!') {
          return source.sdkType('bool', project, library: library);
        }
        final type = expression(operand, source, library: library)?.expandedIn(project);
        if (type == null || type.numericTypeName(project) != null || operator.lexeme == '++' || operator.lexeme == '--') {
          return type;
        }
        return memberType(type, operator.lexeme, operatorArity: 0, invocationSource: source, invocationLibrary: library);

      case ConditionalExpression(:final thenExpression, :final elseExpression):
        return hierarchy.commonType(expression(thenExpression, source, library: library), expression(elseExpression, source, library: library));

      case BinaryExpression():
        return _binaryExpressionType(value, source, library: library);

      case ListLiteral() || SetOrMapLiteral():
        return _literals.collection(value as TypedLiteral, source, library: library);

      case IndexExpression(:final target):
        final type = target == null ? null : receiver(target, nullAware: value.isNullAware);

        if (type == null) {
          return null;
        }

        return memberType(type, '[]', invocationSource: source, invocationLibrary: library);

      case RecordLiteral():
        return _literals.record(value, source, library: library);

      case FunctionExpression(:final body, :final parameters):
        final returns = _returns.resolve(body, source, library: library);

        if (returns == null) {
          return null;
        }

        return callableType(returns, parameters, source, library: library, typeParameters: value.typeParameters);

      case AssignmentExpression(:final rightHandSide):
        return expression(rightHandSide, source, library: library);

      default:
        return null;
    }
  }

  TypeUse? _guard(AstNode node, ReferenceLibrary? library, TypeUse? Function() resolve) {
    final key = library?.syntaxIdentity(node) ?? node;

    if (!_active.add(key)) {
      return null;
    }

    try {
      return resolve();
    } finally {
      _active.remove(key);
    }
  }

  TypeUse? _valueType(StaticValueReference value) => switch (value.node) {
    final VariableDeclaration node => variable(node, value.source, library: value.library),
    final DeclaredIdentifier node => _loopVariableType(node, value.source, library: value.library),
    final CatchClauseParameter node => _catchParameterType(node, value.source, library: value.library),
    final FormalParameter node => parameter(
      node,
      value.source,
      member: node.parent?.parent is ClassMember ? node.parent!.parent! as ClassMember : null,
      library: value.library,
    ),
    final MethodDeclaration node =>
      node.isGetter
          ? methodReturn(node, value.source, library: value.library)
          : functionType(node, value.source, library: value.library, owner: _values.ownerOf(value.source)),
    final FunctionDeclaration node =>
      node.isGetter
          ? TypeUse.fromAnnotation(annotation: node.returnType, source: value.source, library: value.library)
          : functionType(node, value.source, library: value.library),
    _ => null,
  };

  TypeUse? _loopVariableType(DeclaredIdentifier variable, CompilationUnitMember source, {ReferenceLibrary? library}) {
    if (variable.type != null) {
      return TypeUse.fromAnnotation(annotation: variable.type, source: source, library: library);
    }

    final parts = variable.parent;

    if (parts is! ForEachPartsWithDeclaration) {
      return null;
    }

    final iterable = expression(parts.iterable, source, library: library);

    if (iterable == null) {
      return null;
    }

    final asynchronous = parts.parent.awaitKeyword != null;
    final contract = project.languageTypes.generator(asynchronous: asynchronous);
    return hierarchy.argumentsAs(iterable, contract)?.singleOrNull;
  }

  TypeUse? _catchParameterType(CatchClauseParameter parameter, CompilationUnitMember source, {ReferenceLibrary? library}) {
    final clause = parameter.parent! as CatchClause;

    if (identical(parameter, clause.stackTraceParameter)) {
      return project.languageTypes.stackTrace?.instantiate();
    }

    return TypeUse.fromAnnotation(annotation: clause.exceptionType, source: source, library: library);
  }

  TypeUse? _prefixedIdentifierType(
    PrefixedIdentifier value,
    CompilationUnitMember source, {
    ReferenceLibrary? library,
  }) {
    final receiver = _values.lookup(value.prefix.name, value, source, library: library);

    if (receiver == null) {
      final imported = _values.lookup(value.identifier.name, value, source, prefix: value.prefix.name, library: library);

      if (imported != null) {
        return _valueType(imported);
      }

      final ownerType = TypeUse(name: value.prefix.name, source: source, library: library);

      final owner = ownerType.referenceIn(project);

      if (owner != null) {
        return memberType(
          ownerType,
          value.identifier.name,
          staticOnly: true,
          receiverReference: owner,
        );
      }
    }

    final target = _identifierReceiver(value.prefix, receiver, source, library);
    return target == null ? null : memberType(target, value.identifier.name, invocationSource: source, invocationLibrary: library);
  }

  TypeUse _selfType(CompilationUnitMember source, ReferenceLibrary? library) =>
      source.selfType(project, library: library, owner: _values.ownerOf(source));

  // A prefix lookup has already checked lexical bindings, members and imports.
  TypeUse? _identifierReceiver(SimpleIdentifier identifier, StaticValueReference? binding, CompilationUnitMember source, ReferenceLibrary? library) {
    return _guard(
      identifier,
      library,
      () => binding == null ? memberType(_selfType(source, library), identifier.name) : _valueType(binding),
    );
  }

  TypeUse? _methodInvocationType(
    MethodInvocation value,
    CompilationUnitMember source,
    _Receiver resolveReceiver, {
    ReferenceLibrary? library,
  }) {
    final target = value.target;
    final binding = target is SimpleIdentifier ? _values.lookup(target.name, value, source, library: library) : null;
    final prefix = target is SimpleIdentifier && binding == null ? target.name : null;
    final found = target == null || prefix != null ? _values.lookup(value.methodName.name, value, source, prefix: prefix, library: library) : null;

    if (found != null) {
      return invokeType(_valueType(found), value.argumentList, value.typeArguments, source, library: library);
    }

    String? typeName;

    if (target == null) {
      typeName = value.methodName.name;
    } else if (prefix != null) {
      typeName = '$prefix.${value.methodName.name}';
    }

    if (typeName != null) {
      final type = TypeUse(
        name: typeName,
        arguments: value.typeArguments.scopedTypes(source, library: library),
        source: source,
        library: library,
      );

      final reference = type.referenceIn(project);

      if (reference != null) {
        return constructorType(type, value.argumentList, null, reference: reference);
      }
    }

    if (target is PrefixedIdentifier || prefix != null) {
      // Resolve named constructors and static methods before value receivers.
      final ownerName = prefix ?? target!.toSource();
      final ownerType = TypeUse(name: ownerName, source: source, library: library);
      final owner = ownerType.referenceIn(project);

      if (owner != null) {
        final targetOwner = owner.declaration is GenericTypeAlias ? resolveType(ownerType, reference: owner).reference : owner;
        final constructor = targetOwner?.constructors.where((candidate) => candidate.name?.lexeme == value.methodName.name).firstOrNull;

        if (constructor != null) {
          return constructorType(
            ownerType,
            value.argumentList,
            value.methodName.name,
            reference: owner,
            selected: constructor,
          );
        }

        return memberType(
          ownerType,
          value.methodName.name,
          arguments: value.argumentList,
          typeArguments: value.typeArguments,
          invocationSource: source,
          invocationLibrary: library,
          staticOnly: true,
          receiverReference: owner,
        );
      }
    }

    final receiver = switch (target) {
      null => _selfType(source, library),
      SimpleIdentifier() when !value.isNullAware => _identifierReceiver(target, binding, source, library),
      _ => resolveReceiver(target, nullAware: value.isNullAware),
    };
    return receiver == null
        ? null
        : memberType(
            receiver,
            value.methodName.name,
            arguments: value.argumentList,
            typeArguments: value.typeArguments,
            invocationSource: source,
            invocationLibrary: library,
          );
  }

  TypeUse? _binaryExpressionType(
    BinaryExpression value,
    CompilationUnitMember source, {
    ReferenceLibrary? library,
  }) {
    if (const {'==', '!=', '&&', '||'}.contains(value.operator.lexeme)) {
      return source.sdkType('bool', project, library: library);
    }

    final left = expression(value.leftOperand, source, library: library)?.expandedIn(project);
    final right = expression(value.rightOperand, source, library: library);

    if (value.operator.lexeme == '??') {
      if (left != null && left.isSdkType(project, 'Null')) {
        return right;
      }
      return hierarchy.commonType(left?.withoutNull(), right);
    }

    if (left == null || right == null) {
      return null;
    }

    if (left.name == 'dynamic') {
      return TypeUse(name: 'dynamic', source: source, library: library);
    }

    final numericLeft = left.numericTypeName(project);
    final numericRight = right.expandedIn(project).numericTypeName(project);

    if (numericLeft != null && numericRight != null) {
      final String result;

      if (const {'<', '>', '<=', '>='}.contains(value.operator.lexeme)) {
        result = 'bool';
      } else if (value.operator.lexeme == '/') {
        result = 'double';
      } else if (value.operator.lexeme == '~/') {
        result = 'int';
      } else if (numericLeft == 'double' || numericRight == 'double') {
        result = 'double';
      } else {
        result = numericLeft == 'int' && numericRight == 'int' ? 'int' : 'num';
      }

      return source.sdkType(result, project, library: library);
    }

    return memberType(left, value.operator.lexeme, operatorArity: 1, invocationSource: source, invocationLibrary: library);
  }
}
