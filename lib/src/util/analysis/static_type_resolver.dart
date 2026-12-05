import 'package:analyzer/dart/ast/visitor.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/analysis/inherited_type_resolver.dart';
import 'package:heimdall_test/src/util/analysis/static_type_hierarchy.dart';
import 'package:heimdall_test/src/util/extension/formal_parameter_extension.dart';
import 'package:heimdall_test/src/util/extension/parameters/list_extension.dart';
import 'package:heimdall_test/src/util/extension/static_types/compilation_unit_member_extension.dart';
import 'package:heimdall_test/src/util/extension/type_argument_list_extension.dart';
import 'package:heimdall_test/src/util/extension/type_use_extension.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';

/// Best-effort static types over a single immutable imported AST snapshot.
///
/// Null means unknown, never implicit dynamic. Written types take precedence
/// over initializers. Reference reads obey the project's existing allowlist.
/// No rule options or AST nodes from other snapshots are retained here.
final class StaticTypeResolver {
  /// Creates a resolver using the snapshot's shared namespaces and syntax.
  StaticTypeResolver(this.project);

  /// Snapshot whose sources and reference permissions are used.
  final HeimdallProject project;
  late final _values = StaticValueLookup(project);
  final _active = <(AstNode, ReferenceLibrary?)>{};
  final _callbackBindings = <FormalParameter, TypeUse>{};
  final _activeCalls = <(String, ArgumentList)>{};
  late final _hierarchy = StaticTypeHierarchy(project);
  late final _inheritedTypes = InheritedTypeResolver(project, resolveVariable: variable);

  /// The field variable's declared or inferred static type.
  TypeUse? field(HeimdallMember member) => member.variable == null ? null : variable(member.variable!, member.owner);

  /// Whether a known field type admits null; unknown types have no answer.
  bool? fieldIsNullable(HeimdallMember member) {
    final type = field(member);
    if (type == null) {
      return null;
    }
    return _hierarchy.acceptsNull(type);
  }

  /// Resolves the type denoted by a constructor or constant annotation.
  TypeUse? annotation(Annotation annotation, CompilationUnitMember source) {
    if (annotation.arguments != null) {
      final arguments = annotation.typeArguments.scopedTypes(source);
      return TypeUse(annotation.name.name, arguments, false, source).expandedIn(project);
    }
    final type = expression(annotation.name, source);
    return type?.expandedIn(project);
  }

  /// A type name for the existing textual DSL, retaining callback compatibility.
  String? name(TypeUse? type) {
    if (type == null) {
      return null;
    }
    if (type.annotation is GenericFunctionType) {
      return 'Function${type.nullable ? '?' : ''}';
    }
    return type.text;
  }

  /// The method's static return type, including inherited implicit signatures.
  TypeUse? returnType(ClassMember member) => member is MethodDeclaration ? methodReturn(member, member.owner) : null;

  /// Resolves a variable without interpreting its initializer as a runtime type.
  TypeUse? variable(VariableDeclaration variable, CompilationUnitMember source, {ReferenceLibrary? library}) => _guard(variable, library, () {
    final list = variable.parent;
    if (list is! VariableDeclarationList) {
      return null;
    }
    if (list.type != null) {
      return TypeUse.fromAnnotation(list.type, source, library: library);
    }
    if (variable.initializer != null) {
      final inferred = expression(variable.initializer!, source, library: library);
      // Dart normalizes an uncontextualized Null variable type to dynamic.
      return inferred?.name == 'Null' ? TypeUse('dynamic', const [], false, source, library: library) : inferred;
    }
    if (list.parent is FieldDeclaration && !(list.parent! as FieldDeclaration).isStatic) {
      final inherited = _inheritedTypes.resolve(source, variable.name.lexeme, library: library);
      if (inherited != null) {
        return inherited;
      }
    }
    return TypeUse('dynamic', const [], false, source, library: library);
  });

  /// Resolves parameters of members, top-level/local functions and closures.
  TypeUse? parameter(FormalParameter parameter, CompilationUnitMember source, {ClassMember? member, ReferenceLibrary? library}) {
    if (parameter.functionTypedSuffix case final suffix?) {
      return _callable(
        TypeUse.fromAnnotation(parameter.type, source, library: library),
        suffix.formalParameters,
        source,
        library: library,
        typeParameters: suffix.typeParameters,
      )?.withNullability(suffix.question != null);
    }
    if (parameter.type != null) {
      return TypeUse.fromAnnotation(parameter.type, source, library: library);
    }
    if (_callbackBindings[parameter] case final contextual?) {
      return contextual;
    }
    if (parameter is FieldFormalParameter) {
      final field = source.fieldVariables.where((variable) => variable.name.lexeme == parameter.name.lexeme).firstOrNull;
      return field == null ? null : variable(field, source, library: library);
    }
    if (parameter is SuperFormalParameter && member is ConstructorDeclaration && source is ClassDeclaration) {
      return _guard(parameter, library, () => _superParameterType(parameter, member, source, library: library));
    }
    if (member is MethodDeclaration && !member.isStatic) {
      final inherited = _inheritedTypes.resolve(source, member.name.lexeme, method: member, parameter: parameter, library: library);
      if (inherited != null) {
        return inherited;
      }
    }
    return TypeUse('dynamic', const [], false, source, library: library);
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
    final parentType = TypeUse.fromAnnotation(parent, source, library: library);
    final target = parentType.referenceIn(project);
    if (target == null) {
      return null;
    }
    final constructorName = member.initializers.whereType<SuperConstructorInvocation>().firstOrNull?.constructorName?.name;
    final constructor = target.declaration.constructors.where((constructor) => constructor.name?.lexeme == constructorName).firstOrNull;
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
        .parameter(inherited, target.declaration, member: constructor, library: target.library)
        ?.substitute(TypeAssignability.bindingsFor(parentType, target));
  }

  /// Resolves written and inherited method/getter returns using Dart defaults.
  /// Omitted returns on non-overriding methods are dynamic, not their body type.
  TypeUse? methodReturn(MethodDeclaration method, CompilationUnitMember source, {ReferenceLibrary? library}) {
    if (method.returnType != null) {
      return TypeUse.fromAnnotation(method.returnType, source, library: library);
    }
    if (method.isSetter || method.isOperator && method.name.lexeme == '[]=') {
      return source.sdkType('void', project, library: library);
    }
    if (!method.isStatic) {
      final inherited = _inheritedTypes.resolve(source, method.name.lexeme, method: method, library: library);
      if (inherited != null) {
        return inherited;
      }
    }
    return TypeUse('dynamic', const [], false, source, library: library);
  }

  /// Resolves expression types using available syntax; unsupported forms stay unknown.
  TypeUse? expression(Expression value, CompilationUnitMember source, {ReferenceLibrary? library}) => _guard(value, library, () {
    switch (value) {
      case ParenthesizedExpression(:final expression):
        return this.expression(expression, source, library: library);
      case AsExpression(:final type):
        return TypeUse.fromAnnotation(type, source, library: library);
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
        return source.selfType(library: library);
      case ThrowExpression():
        return source.sdkType('Never', project, library: library);
      case InstanceCreationExpression(:final constructorName, :final argumentList):
        return _constructor(TypeUse.fromAnnotation(constructorName.type, source, library: library), argumentList, constructorName.name?.name);
      case SimpleIdentifier(:final name):
        final found = _values.lookup(name, value, source, library: library);
        if (found != null) {
          return _valueType(found);
        }
        return _member(source.selfType(library: library), name);
      case PrefixedIdentifier():
        return value._resolvedStaticType(this, source, library: library);
      case PropertyAccess(:final target, :final propertyName, :final isNullAware):
        if (target == null) {
          return null;
        }
        final receiver = expression(target, source, library: library);
        final type = receiver == null ? null : _member(receiver, propertyName.name);
        return type?.withNullability(type.nullable || isNullAware);
      case MethodInvocation():
        return value._resolvedStaticType(this, source, library: library);
      case FunctionExpressionInvocation(:final function, :final argumentList, :final typeArguments):
        if (function is SimpleIdentifier) {
          final found = _values.lookup(function.name, function, source, library: library);
          if (found != null) {
            return _invokeType(_valueType(found), argumentList, typeArguments, source, library: library);
          }
        }
        return _invokeType(expression(function, source, library: library), argumentList, typeArguments, source, library: library);
      case AwaitExpression(:final expression):
        final type = this.expression(expression, source, library: library);
        return type == null ? null : _hierarchy.awaited(type);
      case PostfixExpression(:final operand, :final operator):
        final type = expression(operand, source, library: library);
        return operator.lexeme == '!' ? type?.withNullability(false) : type;
      case PrefixExpression(:final operand, :final operator):
        return operator.lexeme == '!' ? source.sdkType('bool', project, library: library) : expression(operand, source, library: library);
      case ConditionalExpression(:final thenExpression, :final elseExpression):
        return _hierarchy.commonType(expression(thenExpression, source, library: library), expression(elseExpression, source, library: library));
      case BinaryExpression():
        return value._resolvedStaticType(this, source, library: library);
      case ListLiteral(:final typeArguments, :final elements):
        final explicit = typeArguments.scopedTypes(source, library: library);
        final element = explicit.firstOrNull ?? _collectionElement(elements, source, library: library);
        return element == null ? null : source.sdkType('List', project, arguments: [element], library: library);
      case SetOrMapLiteral():
        return value._resolvedStaticType(this, source, library: library);
      case IndexExpression(:final target, :final isNullAware):
        final type = target == null ? null : expression(target, source, library: library);
        if (type == null) {
          return null;
        }
        final result = _member(type, '[]');
        return result?.withNullability(result.nullable || isNullAware);
      case RecordLiteral():
        return value._resolvedStaticType(this, source, library: library);
      case FunctionExpression(:final body, :final parameters):
        final returns = _body(body, source, library: library);
        if (returns == null) {
          return null;
        }
        return _callable(returns, parameters, source, library: library, typeParameters: value.typeParameters);
      case AssignmentExpression(:final rightHandSide):
        return expression(rightHandSide, source, library: library);
      default:
        return null;
    }
  });

  TypeUse? _guard(AstNode node, ReferenceLibrary? library, TypeUse? Function() resolve) {
    final key = (node, library);
    if (!_active.add(key)) {
      return null;
    }
    try {
      return resolve();
    } finally {
      _active.remove(key);
    }
  }

  TypeUse? _constructor(TypeUse type, ArgumentList arguments, String? name) {
    final declaration = type.referenceIn(project);
    if (declaration == null) {
      return type;
    }
    if (type.arguments.isNotEmpty || declaration.declaration.declaredTypeParameters.isEmpty) {
      return type;
    }
    final constructor = declaration.declaration.constructors.where((constructor) => constructor.name?.lexeme == name).firstOrNull;
    final inferred = <String, TypeUse>{};
    if (constructor != null) {
      _inferArguments(
        constructor.parameters.parameters,
        arguments,
        declaration.declaration,
        type.source,
        inferred,
        formalLibrary: declaration.library,
        actualLibrary: type.library,
      );
    }
    final defaults = TypeAssignability.bindingsFor(type, declaration);
    return TypeUse(
      type.name,
      [for (final parameter in declaration.declaration.declaredTypeParameters) inferred[parameter.name.lexeme] ?? defaults[parameter.name.lexeme]!],
      type.nullable,
      type.source,
      library: type.library,
    );
  }

  void _inferArguments(
    List<FormalParameter> parameters,
    ArgumentList arguments,
    CompilationUnitMember formalSource,
    CompilationUnitMember actualSource,
    Map<String, TypeUse> inferred, {
    ReferenceLibrary? formalLibrary,
    ReferenceLibrary? actualLibrary,
    Map<String, TypeUse> context = const {},
  }) {
    for (final (formal, argument) in parameters.matchedArguments(arguments)) {
      final type = formal.inferenceAnnotation(formalSource);
      var argumentExpression = argument;
      while (argumentExpression is ParenthesizedExpression) {
        argumentExpression = argumentExpression.expression;
      }
      final suffix = formal.functionTypedSuffix;
      final functionType = type is GenericFunctionType ? type : null;
      if (argumentExpression is FunctionExpression && (suffix != null || functionType != null)) {
        final formalParameters = suffix?.formalParameters.parameters ?? functionType?.parameters.parameters ?? <FormalParameter>[];
        final actualParameters = argumentExpression.parameters?.parameters ?? <FormalParameter>[];
        final previous = {..._callbackBindings};
        try {
          for (final actual in actualParameters) {
            final target = formalParameters.correspondingParameter(actual, actualParameters);
            if (target?.type != null) {
              _callbackBindings[actual] = TypeUse.fromAnnotation(target!.type, formalSource, library: formalLibrary).substitute(inferred);
            }
          }
          final returns = _body(argumentExpression.body, actualSource, library: actualLibrary);
          final expectedReturn = functionType?.returnType ?? type;
          if (expectedReturn != null && returns != null) {
            _infer(TypeUse.fromAnnotation(expectedReturn, formalSource, library: formalLibrary), returns, inferred);
          }
        } finally {
          _callbackBindings
            ..clear()
            ..addAll(previous);
        }
        continue;
      }
      final actual = expression(argumentExpression, actualSource, library: actualLibrary);
      final owner = formal.parent?.parent;
      final pattern = parameter(formal, formalSource, member: owner is ClassMember ? owner : null, library: formalLibrary);
      if (pattern != null && actual != null) {
        _infer(pattern.substitute(context), actual, inferred);
      }
    }
  }

  void _infer(TypeUse formal, TypeUse value, Map<String, TypeUse> inferred) {
    final pattern = formal.expandedIn(project);
    final actual = value.expandedIn(project);
    if (pattern.isSdkType(project, 'FutureOr', libraryUri: 'dart:async') &&
        pattern.arguments.length == 1 &&
        !actual.isSdkType(project, 'Future', libraryUri: 'dart:async') &&
        !actual.isSdkType(project, 'FutureOr', libraryUri: 'dart:async')) {
      _infer(pattern.arguments.single, actual, inferred);
      return;
    }
    if (pattern.arguments.isEmpty &&
        (pattern.parameter != null || pattern.annotation is NamedType && project.typeSyntax.parameterOf(pattern.annotation! as NamedType) != null)) {
      inferred[pattern.name] = inferred.containsKey(pattern.name) ? _hierarchy.commonType(inferred[pattern.name], actual) ?? actual : actual;
      return;
    }
    final target = pattern.referenceIn(project);
    if (target == null || pattern.arguments.isEmpty) {
      return;
    }
    // Match declaration identity and instantiated supertypes. A List<int>
    // argument supplies Iterable<int>, even across aliases and import prefixes.
    final matching = _hierarchy.supertypes(actual).where((type) => type.referenceIn(project)?.declaration == target.declaration).firstOrNull;
    if (matching == null) {
      return;
    }
    final arguments = matching.arguments.isEmpty ? TypeAssignability.bindingsFor(matching, target).values.toList() : matching.arguments;
    if (pattern.arguments.length != arguments.length) {
      return;
    }
    for (var i = 0; i < pattern.arguments.length; i++) {
      _infer(pattern.arguments[i], arguments[i], inferred);
    }
  }

  TypeUse? _member(
    TypeUse receiver,
    String name, {
    CompilationUnitMember? invocationSource,
    ReferenceLibrary? invocationLibrary,
    bool staticOnly = false,
    Set<CompilationUnitMember>? visiting,
    ArgumentList? arguments,
    TypeArgumentList? typeArguments,
  }) {
    final caller = invocationSource ?? receiver.source;
    final callerLibrary = invocationSource == null ? receiver.library : invocationLibrary;
    if (receiver.name == 'dynamic') {
      return receiver;
    }
    final expandedReceiver = receiver.expandedIn(project);
    final shape = expandedReceiver.annotation;
    if (shape is GenericFunctionType && name == 'call') {
      return arguments == null ? expandedReceiver : _invokeType(expandedReceiver, arguments, typeArguments, caller, library: callerLibrary);
    }
    if (shape is RecordTypeAnnotation) {
      return expandedReceiver.recordComponent(name);
    }
    final reference = expandedReceiver.referenceIn(project);
    if (reference == null) {
      return null;
    }
    final declaration = reference.declaration;
    final active = visiting ?? <CompilationUnitMember>{};
    if (!active.add(declaration)) {
      return null;
    }
    try {
      final bindings = TypeAssignability.bindingsFor(expandedReceiver, reference);
      for (final field in declaration.fields.where((field) => !staticOnly || field.isStatic)) {
        final variable = field.fields.variables.where((variable) => variable.name.lexeme == name).firstOrNull;
        if (variable != null) {
          final type = this.variable(variable, declaration, library: reference.library)?.substitute(bindings);
          return arguments == null ? type : _invokeType(type, arguments, typeArguments, caller, library: callerLibrary);
        }
      }
      for (final method in declaration.methods.where(
        (method) => method.name.lexeme == name && !method.isSetter && (!staticOnly || method.isStatic),
      )) {
        if (method.isGetter || arguments == null && method.isOperator) {
          final type = methodReturn(method, declaration, library: reference.library)?.substitute(bindings);
          return arguments == null ? type : _invokeType(type, arguments, typeArguments, caller, library: callerLibrary);
        }
        final type = _functionType(method, declaration, library: reference.library)?.substitute(bindings);
        return arguments == null ? type : _invokeType(type, arguments, typeArguments, caller, library: callerLibrary);
      }
      if (!staticOnly) {
        for (final parent in project.typeSyntax.memberParentsOf(declaration)) {
          final type = TypeUse.fromAnnotation(parent, declaration, library: reference.library).substitute(bindings);
          final result = _member(
            type,
            name,
            invocationSource: invocationSource,
            invocationLibrary: invocationLibrary,
            visiting: active,
            arguments: arguments,
            typeArguments: typeArguments,
          );
          if (result != null) {
            return result;
          }
        }
      }
      return null;
    } finally {
      active.remove(declaration);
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
      node.isGetter ? methodReturn(node, value.source, library: value.library) : _functionType(node, value.source, library: value.library),
    final FunctionDeclaration node =>
      node.isGetter
          ? TypeUse.fromAnnotation(node.returnType, value.source, library: value.library)
          : _functionType(node, value.source, library: value.library),
    _ => null,
  };

  TypeUse? _loopVariableType(DeclaredIdentifier variable, CompilationUnitMember source, {ReferenceLibrary? library}) {
    if (variable.type != null) {
      return TypeUse.fromAnnotation(variable.type, source, library: library);
    }
    final parts = variable.parent;
    if (parts is! ForEachPartsWithDeclaration) {
      return null;
    }
    final iterable = expression(parts.iterable, source, library: library);
    if (iterable == null) {
      return null;
    }
    final type = _hierarchy
        .supertypes(iterable)
        .where((type) => type.isSdkType(project, 'Iterable') || type.isSdkType(project, 'Stream', libraryUri: 'dart:async'))
        .firstOrNull;
    return type?.arguments.length == 1 ? type!.arguments.single : null;
  }

  TypeUse _catchParameterType(CatchClauseParameter parameter, CompilationUnitMember source, {ReferenceLibrary? library}) {
    final clause = parameter.parent! as CatchClause;
    if (identical(parameter, clause.stackTraceParameter)) {
      return source.sdkType('StackTrace', project, library: library);
    }
    return TypeUse.fromAnnotation(clause.exceptionType, source, library: library);
  }

  TypeUse? _invokeType(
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
      return type;
    }
    final key = (type.comparisonKey, arguments);
    if (!_activeCalls.add(key)) {
      return null;
    }
    try {
      final signature = type.annotation;
      if (signature is! GenericFunctionType) {
        return _member(type, 'call', arguments: arguments, typeArguments: typeArguments, invocationSource: source, invocationLibrary: library);
      }
      final original = type.function;
      final formals = (original?.typeParameters ?? signature.typeParameters)?.typeParameters ?? <TypeParameter>[];
      final formalSource = original?.source ?? type.source;
      final formalLibrary = original?.library ?? type.library;
      final parameters = original?.parameters ?? signature.parameters;
      final explicit = typeArguments.scopedTypes(source, library: library);
      final context = {...type.bindings};
      for (var i = 0; i < formals.length; i++) {
        context.remove(formals[i].name.lexeme);
        if (i < explicit.length) {
          context[formals[i].name.lexeme] = explicit[i];
        }
      }
      final inferred = {...context};
      _inferArguments(
        parameters.parameters,
        arguments,
        formalSource,
        source,
        inferred,
        formalLibrary: formalLibrary,
        actualLibrary: library,
        context: context,
      );
      inferred.addAll(TypeAssignability.instantiateParameters(formals, inferred, formalSource, library: formalLibrary));
      final returns = original?.returnType ?? TypeUse.fromAnnotation(signature.returnType, type.source, library: type.library);
      return returns.instantiateReturn(formals.toSet(), inferred);
    } finally {
      _activeCalls.remove(key);
    }
  }

  TypeUse? _functionType(AstNode node, CompilationUnitMember source, {ReferenceLibrary? library}) {
    final FormalParameterList? parameters;
    final TypeParameterList? typeParameters;
    final TypeUse? returns;
    switch (node) {
      case MethodDeclaration():
        parameters = node.parameters;
        typeParameters = node.typeParameters;
        returns = methodReturn(node, source, library: library);
      case FunctionDeclaration():
        parameters = node.functionExpression.parameters;
        typeParameters = node.functionExpression.typeParameters;
        final isInferredLocal = node.returnType == null && node.parent is! CompilationUnit;
        returns = isInferredLocal
            ? _body(node.functionExpression.body, source, library: library)
            : TypeUse.fromAnnotation(node.returnType, source, library: library);
      default:
        return null;
    }
    if (returns == null) {
      return null;
    }
    return _callable(returns, parameters, source, member: node is ClassMember ? node : null, library: library, typeParameters: typeParameters);
  }

  TypeUse? _callable(
    TypeUse returns,
    FormalParameterList? parameters,
    CompilationUnitMember source, {
    ClassMember? member,
    ReferenceLibrary? library,
    TypeParameterList? typeParameters,
  }) {
    final required = <String>[];
    final optional = <String>[];
    final named = <String>[];
    final bindings = <String, TypeUse>{};
    String spelling(TypeUse type) {
      // Function-local binders must remain in the synthetic function's scope.
      if (typeParameters != null) {
        return type.text;
      }
      final key = '_inferredFunction${bindings.length}';
      bindings[key] = type;
      return key;
    }

    final returnName = spelling(returns);
    for (final formal in parameters?.parameters ?? <FormalParameter>[]) {
      final type = parameter(formal, source, member: member, library: library);
      if (type == null) {
        return null;
      }
      final name = spelling(type);
      if (formal.isNamed) {
        named.add('${formal.isRequiredNamed ? 'required ' : ''}$name ${formal.name?.lexeme ?? '_'}');
      } else if (formal.isOptionalPositional) {
        optional.add(name);
      } else {
        required.add(name);
      }
    }
    final components = [...required, if (optional.isNotEmpty) '[${optional.join(', ')}]', if (named.isNotEmpty) '{${named.join(', ')}}'];
    final rendered = TypeUse.parse(
      '$returnName Function${typeParameters?.toSource() ?? ''}(${components.join(', ')})',
      source,
      library: library,
    ).substitute(bindings);
    return TypeUse(
      rendered.name,
      rendered.arguments,
      rendered.nullable,
      rendered.source,
      annotation: rendered.annotation,
      bindings: rendered.bindings,
      library: rendered.library,
      function: FunctionTypeUse(returns, parameters, typeParameters, source, library: library),
    );
  }

  TypeUse? _body(FunctionBody body, CompilationUnitMember source, {ReferenceLibrary? library}) {
    TypeUse? result;
    if (body is ExpressionFunctionBody) {
      result = expression(body.expression, source, library: library);
    } else if (body is BlockFunctionBody) {
      final visitor = _Returns();
      body.block.accept(visitor);
      final values = body.isGenerator
          ? visitor.yields.map((yielded) => _yieldedType(yielded, source, asynchronous: body.isAsynchronous, library: library)).toList()
          : visitor.values
                .map((value) => value == null ? source.sdkType('Null', project, library: library) : expression(value, source, library: library))
                .toList();
      if (!body.isGenerator && values.isNotEmpty) {
        final completesNormally = _canCompleteNormally(body.block);
        if (completesNormally == null) {
          return null;
        }
        if (completesNormally) {
          values.add(source.sdkType('Null', project, library: library));
        }
      }
      result = values.isEmpty ? source.sdkType('Null', project, library: library) : _hierarchy.commonTypeOf(values, source, library: library);
    }
    if (result == null) {
      return null;
    }
    if (body.isGenerator) {
      return source.sdkType(body.isAsynchronous ? 'Stream' : 'Iterable', project, arguments: [result], library: library);
    }
    if (body.isAsynchronous) {
      return source.sdkType('Future', project, arguments: [_hierarchy.awaited(result)], library: library);
    }
    return result;
  }

  TypeUse? _yieldedType(YieldStatement statement, CompilationUnitMember source, {required bool asynchronous, ReferenceLibrary? library}) {
    final type = expression(statement.expression, source, library: library);
    if (type == null || statement.star == null) {
      return type;
    }
    final container = _hierarchy
        .supertypes(type)
        .where(
          (candidate) => candidate.isSdkType(project, asynchronous ? 'Stream' : 'Iterable', libraryUri: asynchronous ? 'dart:async' : 'dart:core'),
        )
        .firstOrNull;
    return container?.arguments.singleOrNull;
  }

  TypeUse? _collectionElement(Iterable<CollectionElement> elements, CompilationUnitMember source, {ReferenceLibrary? library}) {
    final types = <TypeUse?>[];
    for (final element in elements) {
      if (element is Expression) {
        types.add(expression(element, source, library: library));
      } else if (element is SpreadElement) {
        final type = expression(element.expression, source, library: library);
        types.add(type?.arguments.length == 1 ? type!.arguments.single : null);
      } else if (element is IfElement) {
        types.add(_collectionElement([element.thenElement, ?element.elseElement], source, library: library));
      } else if (element is ForElement) {
        types.add(_collectionElement([element.body], source, library: library));
      } else {
        return null;
      }
    }
    return _hierarchy.commonTypeOf(types, source, library: library);
  }
}

final class _Returns extends RecursiveAstVisitor<void> {
  final values = <Expression?>[];
  final yields = <YieldStatement>[];
  @override
  void visitFunctionExpression(FunctionExpression node) {}
  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {}
  @override
  void visitReturnStatement(ReturnStatement node) => values.add(node.expression);
  @override
  void visitYieldStatement(YieldStatement node) => yields.add(node);
}

// Unknown control flow must not be mistaken for a proven implicit null return.
bool? _canCompleteNormally(Statement statement) {
  switch (statement) {
    case ReturnStatement():
      return false;
    case ExpressionStatement(:final expression):
      return expression is! ThrowExpression && expression is! RethrowExpression;
    case Block(:final statements):
      bool? completes = true;
      for (final child in statements) {
        final next = _canCompleteNormally(child);
        if (next == false) {
          return false;
        }
        if (next == null) {
          completes = null;
        }
      }
      return completes;
    case IfStatement(:final expression, :final thenStatement, :final elseStatement):
      if (expression is BooleanLiteral) {
        if (expression.value) {
          return _canCompleteNormally(thenStatement);
        }
        return elseStatement == null ? true : _canCompleteNormally(elseStatement);
      }
      final thenCompletes = _canCompleteNormally(thenStatement);
      final elseCompletes = elseStatement == null ? true : _canCompleteNormally(elseStatement);
      return thenCompletes == true || elseCompletes == true
          ? true
          : thenCompletes == false && elseCompletes == false
          ? false
          : null;
    case TryStatement(:final body, :final catchClauses, :final finallyBlock):
      final finallyCompletes = finallyBlock == null ? true : _canCompleteNormally(finallyBlock);
      if (finallyCompletes != true) {
        return finallyCompletes;
      }
      final branches = [_canCompleteNormally(body), for (final clause in catchClauses) _canCompleteNormally(clause.body)];
      return branches.contains(true)
          ? true
          : branches.contains(null)
          ? null
          : false;
    case VariableDeclarationStatement() ||
        PatternVariableDeclarationStatement() ||
        FunctionDeclarationStatement() ||
        EmptyStatement() ||
        AssertStatement():
      return true;
    default:
      return null;
  }
}

extension _PrefixedIdentifierTypes on PrefixedIdentifier {
  TypeUse? _resolvedStaticType(StaticTypeResolver resolver, CompilationUnitMember source, {ReferenceLibrary? library}) {
    final project = resolver.project;
    final receiver = resolver._values.lookup(prefix.name, this, source, library: library);
    if (receiver == null) {
      final imported = resolver._values.lookup(identifier.name, this, source, prefix: prefix.name, library: library);
      if (imported != null) {
        return resolver._valueType(imported);
      }
      final owner = TypeUse(prefix.name, const [], false, source, library: library).referenceIn(project);
      if (owner != null) {
        return resolver._member(TypeUse(prefix.name, const [], false, source, library: library), identifier.name, staticOnly: true);
      }
    }
    final target = resolver.expression(prefix, source, library: library);
    return target == null ? null : resolver._member(target, identifier.name);
  }
}

extension _MethodInvocationTypes on MethodInvocation {
  TypeUse? _resolvedStaticType(StaticTypeResolver resolver, CompilationUnitMember source, {ReferenceLibrary? library}) {
    final project = resolver.project;
    final target = this.target;
    final prefix = target is SimpleIdentifier && resolver._values.lookup(target.name, this, source, library: library) == null ? target.name : null;
    final found = target == null || prefix != null ? resolver._values.lookup(methodName.name, this, source, prefix: prefix, library: library) : null;
    if (found != null) {
      return resolver._invokeType(resolver._valueType(found), argumentList, typeArguments, source, library: library);
    }
    String? typeName;
    if (target == null) {
      typeName = methodName.name;
    } else if (prefix != null) {
      typeName = '$prefix.${methodName.name}';
    }
    if (typeName != null) {
      final type = TypeUse(typeName, typeArguments.scopedTypes(source, library: library), false, source, library: library);
      if (type.referenceIn(project) != null) {
        return resolver._constructor(type, argumentList, null);
      }
    }
    if (target != null) {
      // Resolve named constructors and static methods before value receivers.
      final ownerName = target.toSource();
      final ownerType = TypeUse(ownerName, const [], false, source, library: library);
      final owner = ownerType.referenceIn(project);
      if (owner != null && (target is! SimpleIdentifier || resolver._values.lookup(target.name, this, source, library: library) == null)) {
        if (owner.declaration.constructors.any((constructor) => constructor.name?.lexeme == methodName.name)) {
          return resolver._constructor(ownerType, argumentList, methodName.name);
        }
        return resolver._member(
          ownerType,
          methodName.name,
          arguments: argumentList,
          typeArguments: typeArguments,
          invocationSource: source,
          invocationLibrary: library,
          staticOnly: true,
        );
      }
    }
    final receiver = target == null ? source.selfType(library: library) : resolver.expression(target, source, library: library);
    final result = receiver == null
        ? null
        : resolver._member(
            receiver,
            methodName.name,
            arguments: argumentList,
            typeArguments: typeArguments,
            invocationSource: source,
            invocationLibrary: library,
          );
    return result?.withNullability(result.nullable || isNullAware);
  }
}

extension _BinaryExpressionTypes on BinaryExpression {
  TypeUse? _resolvedStaticType(StaticTypeResolver resolver, CompilationUnitMember source, {ReferenceLibrary? library}) {
    final project = resolver.project;
    if (const {'==', '!=', '<', '>', '<=', '>=', '&&', '||'}.contains(operator.lexeme)) {
      return source.sdkType('bool', project, library: library);
    }
    final left = resolver.expression(leftOperand, source, library: library);
    final right = resolver.expression(rightOperand, source, library: library);
    if (operator.lexeme == '??') {
      return resolver._hierarchy.commonType(left?.withNullability(false), right);
    }
    if (left == null || right == null) {
      return null;
    }
    if (left.name == 'dynamic' || right.name == 'dynamic') {
      return TypeUse('dynamic', const [], false, source, library: library);
    }
    final numericLeft = left.numericTypeName(project);
    final numericRight = right.numericTypeName(project);
    if (numericLeft != null && numericRight != null) {
      final String result;
      if (operator.lexeme == '/') {
        result = 'double';
      } else if (operator.lexeme == '~/') {
        result = 'int';
      } else if (numericLeft == 'double' || numericRight == 'double') {
        result = 'double';
      } else {
        result = numericLeft == 'int' && numericRight == 'int' ? 'int' : 'num';
      }
      return source.sdkType(result, project, library: library);
    }
    return resolver._member(left, operator.lexeme);
  }
}

extension _SetOrMapLiteralTypes on SetOrMapLiteral {
  TypeUse? _resolvedStaticType(StaticTypeResolver resolver, CompilationUnitMember source, {ReferenceLibrary? library}) {
    final project = resolver.project;
    final explicit = typeArguments.scopedTypes(source, library: library);
    final map = explicit.length == 2 || elements.isEmpty && explicit.isEmpty || elements.any((element) => element is MapLiteralEntry);
    if (map) {
      if (explicit.length == 2) {
        return source.sdkType('Map', project, arguments: explicit, library: library);
      }
      final entries = elements.whereType<MapLiteralEntry>().toList();
      if (entries.length != elements.length) {
        return null;
      }
      final key = resolver._hierarchy.commonTypeOf(
        entries.map((entry) => resolver.expression(entry.key, source, library: library)),
        source,
        library: library,
      );
      final item = resolver._hierarchy.commonTypeOf(
        entries.map((entry) => resolver.expression(entry.value, source, library: library)),
        source,
        library: library,
      );
      return key == null || item == null ? null : source.sdkType('Map', project, arguments: [key, item], library: library);
    }
    final element = explicit.firstOrNull ?? resolver._collectionElement(elements, source, library: library);
    return element == null ? null : source.sdkType('Set', project, arguments: [element], library: library);
  }
}

extension _RecordLiteralTypes on RecordLiteral {
  TypeUse? _resolvedStaticType(StaticTypeResolver resolver, CompilationUnitMember source, {ReferenceLibrary? library}) {
    final positional = <String>[];
    final named = <String>[];
    final bindings = <String, TypeUse>{};
    for (final field in fields) {
      final type = resolver.expression(field.fieldExpression, source, library: library);
      if (type == null) {
        return null;
      }
      final key = '_inferredRecord${bindings.length}';
      bindings[key] = type;
      if (field is RecordLiteralNamedField) {
        named.add('$key ${field.name.lexeme}');
      } else {
        positional.add(key);
      }
    }
    return TypeUse.parse(
      '(${[...positional, if (named.isNotEmpty) '{${named.join(', ')}}'].join(', ')}${positional.length == 1 && named.isEmpty ? ',' : ''})',
      source,
      library: library,
    ).substitute(bindings);
  }
}
