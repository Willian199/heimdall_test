import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/analysis/static_expression_context.dart';
import 'package:heimdall_test/src/util/analysis/static_return_type_resolver.dart';
import 'package:heimdall_test/src/util/analysis/structural_type.dart';
import 'package:heimdall_test/src/util/analysis/type_relations.dart';
import 'package:heimdall_test/src/util/extension/parameters/list_extension.dart';
import 'package:heimdall_test/src/util/extension/type_use_extension.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

/// Infers type arguments and scopes callback parameters to one evaluation.
@internal
mixin StaticArgumentInference implements StaticExpressionContext {
  final _callbackBindings = <({FormalParameter parameter, TypeUse type})>[];

  TypeUse? contextualType(FormalParameter parameter) =>
      _callbackBindings.reversed.where((binding) => identical(binding.parameter, parameter)).firstOrNull?.type;

  TypeUse? parameter(
    FormalParameter parameter,
    CompilationUnitMember source, {
    ClassMember? member,
    ReferenceLibrary? library,
    HeimdallDeclaration? owner,
  });

  void inferArguments(
    List<FormalParameter> parameters,
    ArgumentList arguments,
    CompilationUnitMember formalSource,
    CompilationUnitMember actualSource,
    Map<String, TypeUse> inferred, {
    HeimdallDeclaration? formalOwner,
    ReferenceLibrary? formalLibrary,
    ReferenceLibrary? actualLibrary,
    Map<String, TypeUse> context = const {},
  }) {
    for (final (formal, argument) in parameters.matchedArguments(arguments)) {
      final owner = formal.parent?.parent;
      final declared = parameter(formal, formalSource, member: owner is ClassMember ? owner : null, library: formalLibrary, owner: formalOwner);
      if (declared == null) {
        continue;
      }
      final pattern = declared.substitute(substitutions: context);
      final input = argument.unParenthesized;
      if (input is FunctionExpression) {
        final callback = pattern.expandedIn(project);
        if (callback.function case final signature?) {
          _inferCallback(input, actualSource, actualLibrary, signature, inferred);
          continue;
        }
      }
      final actual = expression(input, actualSource, library: actualLibrary);
      if (actual != null) {
        _infer(pattern, actual, inferred);
      }
    }
  }

  // An inner callback can read its enclosing parameters. Only bindings
  // introduced by this expression are removed when leaving the body.
  void _inferCallback(
    FunctionExpression input,
    CompilationUnitMember source,
    ReferenceLibrary? library,
    FunctionTypeUse signature,
    Map<String, TypeUse> inferred,
  ) {
    final parameters = input.parameters?.parameters ?? <FormalParameter>[];
    final start = _callbackBindings.length;
    try {
      for (final (index, actual) in parameters.indexed) {
        final target = actual.isNamed
            ? signature.inputs.where((input) => input.name == actual.name?.lexeme).firstOrNull
            : signature.inputs.elementAtOrNull(index);
        if (target != null) {
          _callbackBindings.add((parameter: actual, type: target.type.substitute(substitutions: inferred)));
        }
      }
      final returns = StaticReturnTypeResolver(this).resolve(input.body, source, library: library);
      if (returns != null) {
        _infer(signature.returnType, returns, inferred);
      }
    } finally {
      _callbackBindings.removeRange(start, _callbackBindings.length);
    }
  }

  // Preserve the original type when an alias is cyclic or malformed.
  ResolvedTypeUse resolveType(
    TypeUse type, {
    ReferenceTypeDeclaration? reference,
  }) {
    final initial = reference ?? type.referenceIn(project);
    final resolved = TypeRelations.resolveRelationshipType(
      type,
      project,
      initialLookup: (reference: initial),
    );

    return resolved ?? (type: type, reference: initial);
  }

  void _infer(TypeUse formal, TypeUse value, Map<String, TypeUse> inferred) {
    final resolvedFormal = resolveType(formal);
    final resolvedValue = resolveType(value);
    final pattern = resolvedFormal.type;
    final actual = resolvedValue.type;
    final target = resolvedFormal.reference;

    final shape = pattern.function;
    final argumentShape = actual.function;
    if (shape != null && argumentShape != null) {
      if (shape.binders.isEmpty && argumentShape.binders.isEmpty) {
        _infer(shape.returnType, argumentShape.returnType, inferred);
      }
      return;
    }
    if (pattern.recordShape != null && actual.recordShape != null) {
      for (final (_, left, right) in pattern.recordFieldsWith(actual) ?? const <(String?, TypeUse, TypeUse)>[]) {
        _infer(left, right, inferred);
      }
      return;
    }

    if (pattern.arguments.isEmpty) {
      final annotation = pattern.annotation;
      final lexical = annotation is NamedType && annotation.lexicalTypeParameter != null;

      if (pattern.parameter != null || lexical) {
        final previous = inferred[pattern.name];
        inferred[pattern.name] = previous == null ? actual : hierarchy.commonType(previous, actual) ?? actual;
      }

      return;
    }

    if (target == null) {
      return;
    }

    if (TypeRelations.isFutureOr(target) && pattern.arguments.length == 1) {
      final projected = hierarchy.futureSupertype(actual, reference: resolvedValue.reference);
      _infer(pattern.arguments.single, projected?.arguments.singleOrNull ?? actual, inferred);
      return;
    }

    // Match declaration identity and instantiated supertypes. A List<int>
    // argument supplies Iterable<int>, even across aliases and import prefixes.
    final matching = resolvedValue.reference == target
        ? actual
        : hierarchy.firstSupertypeWhere(actual, (reference) => reference == target, reference: resolvedValue.reference);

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
}
