import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/analysis/static_expression_context.dart';
import 'package:heimdall_test/src/util/analysis/static_return_type_resolver.dart';
import 'package:heimdall_test/src/util/analysis/structural_type.dart';
import 'package:heimdall_test/src/util/analysis/type_relations.dart';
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

  /// Follow bounds and contextual inputs that can affect the return type.
  void includeInferenceDependencies(
    Set<TypeParameter> needed,
    Set<TypeParameter> unbound,
    Iterable<TypeUse> callbacks,
  ) {
    final pending = needed.toList();
    void include(Iterable<TypeParameter> parameters) {
      for (final parameter in parameters) {
        if (unbound.contains(parameter) && needed.add(parameter)) {
          pending.add(parameter);
        }
      }
    }

    while (pending.isNotEmpty && needed.length < unbound.length) {
      final parameter = pending.removeLast();
      include(TypeRelations.referencedParameters(parameter.bound));
      for (final callback in callbacks) {
        if (!callback.referencedParameters.contains(parameter)) {
          continue;
        }
        final function = callback.function ?? callback.expandedIn(project).function;
        if (function != null && function.returnType.referencedParameters.contains(parameter)) {
          include(function.inputs.expand((input) => input.type.referencedParameters));
        }
      }
    }
  }

  void inferArgument(
    TypeUse pattern,
    Expression input,
    CompilationUnitMember actualSource,
    Map<String, TypeUse> inferred, {
    required Set<TypeParameter> inferable,
    ReferenceLibrary? actualLibrary,
  }) {
    if (!pattern.referencedParameters.any(inferable.contains)) {
      return;
    }
    if (input is FunctionExpression) {
      final signature = pattern.function ?? pattern.expandedIn(project).function;
      if (signature != null) {
        if (signature.returnType.referencedParameters.any(inferable.contains)) {
          _inferCallback(input, actualSource, actualLibrary, signature, inferred, inferable);
        }
        return;
      }
    }
    final actual = expression(input, actualSource, library: actualLibrary);
    if (actual != null) {
      _infer(pattern, actual, inferred, inferable);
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
    Set<TypeParameter> inferable,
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
        _infer(signature.returnType, returns, inferred, inferable);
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

  void _infer(TypeUse formal, TypeUse value, Map<String, TypeUse> inferred, Set<TypeParameter> inferable) {
    void inferComponent(TypeUse pattern, TypeUse actual) {
      if (pattern.referencedParameters.any(inferable.contains)) {
        _infer(pattern, actual, inferred, inferable);
      }
    }

    final resolvedFormal = resolveType(formal);
    final resolvedValue = resolveType(value);
    final pattern = resolvedFormal.type;
    final actual = resolvedValue.type;
    final target = resolvedFormal.reference;

    final shape = pattern.function;
    final argumentShape = actual.function;
    if (shape != null && argumentShape != null) {
      if (shape.binders.isEmpty && argumentShape.binders.isEmpty) {
        inferComponent(shape.returnType, argumentShape.returnType);
      }
      return;
    }
    if (pattern.recordShape != null && actual.recordShape != null) {
      for (final (_, left, right) in pattern.recordFieldsWith(actual) ?? const <(String?, TypeUse, TypeUse)>[]) {
        inferComponent(left, right);
      }
      return;
    }

    if (pattern.arguments.isEmpty) {
      if (inferable.contains(pattern.lexicalParameter)) {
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
      inferComponent(pattern.arguments.single, projected?.arguments.singleOrNull ?? actual);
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
      inferComponent(pattern.arguments[i], arguments[i]);
    }
  }
}
