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
    ArgumentConstraints inferred, {
    Map<String, TypeUse> context = const {},
    ReferenceLibrary? actualLibrary,
  }) {
    if (!pattern.referencedParameters.any(inferred.contains)) {
      return;
    }
    if (input is FunctionExpression) {
      final signature = pattern.function ?? pattern.expandedIn(project).function;
      if (signature != null) {
        _inferCallback(input, actualSource, actualLibrary, signature, inferred, context);
        return;
      }
    }
    final actual = expression(input, actualSource, library: actualLibrary);
    if (actual != null) {
      _infer(pattern, actual, inferred);
    }
  }

  // An inner callback can read its enclosing parameters. Only bindings
  // introduced by this expression are removed when leaving the body.
  void _inferCallback(
    FunctionExpression input,
    CompilationUnitMember source,
    ReferenceLibrary? library,
    FunctionTypeUse signature,
    ArgumentConstraints inferred,
    Map<String, TypeUse> context,
  ) {
    final parameters = input.parameters?.parameters ?? <FormalParameter>[];
    final inferReturn = signature.returnType.referencedParameters.any(inferred.contains);
    final start = _callbackBindings.length;
    try {
      for (final (index, actual) in parameters.indexed) {
        final target = signature.inputAt(index, actual.isNamed ? actual.name?.lexeme : null);
        if (target != null) {
          if (actual.type == null && actual.functionTypedSuffix == null) {
            if (inferReturn) {
              _callbackBindings.add((parameter: actual, type: target.type.substitute(substitutions: inferred.substitutions(context))));
            }
          } else if (target.type.referencedParameters.any(inferred.contains)) {
            final declared = parameter(actual, source, library: library);
            if (declared != null) {
              _infer(target.type, declared, inferred, upper: true);
            }
          }
        }
      }
      if (!inferReturn) {
        return;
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

  void _infer(TypeUse formal, TypeUse value, ArgumentConstraints inferred, {bool upper = false}) {
    void inferComponent(TypeUse pattern, TypeUse actual) {
      if (pattern.referencedParameters.any(inferred.contains)) {
        _infer(pattern, actual, inferred, upper: upper);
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
        for (final (index, input) in shape.inputs.indexed) {
          final other = argumentShape.inputAt(index, input.name);
          if (other != null && input.type.referencedParameters.any(inferred.contains)) {
            _infer(input.type, other.type, inferred, upper: !upper);
          }
        }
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
      if (pattern.lexicalParameter case final parameter? when inferred.contains(parameter)) {
        final candidate = pattern.nullable && actual.nullable ? actual.withNullability(nullable: false) : actual;
        inferred.constrain(parameter, candidate, upper: upper);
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

/// Keeps callback input bounds separate from evidence supplied by values.
/// The join of lower bounds takes precedence when both kinds are available.
@internal
final class ArgumentConstraints {
  ArgumentConstraints(this.hierarchy, Iterable<TypeParameter> parameters) : _bounds = [for (final parameter in parameters) _Bounds(parameter)];

  final StaticTypeHierarchy hierarchy;
  final List<_Bounds> _bounds;

  bool contains(TypeParameter parameter) => _bounds.any((bound) => identical(bound.parameter, parameter));

  void constrain(TypeParameter parameter, TypeUse candidate, {required bool upper}) {
    final bound = _bounds.firstWhere((bound) => identical(bound.parameter, parameter));
    if (upper) {
      final previous = bound.upper;
      bound.upper = previous == null ? candidate : hierarchy.parameterMeet(previous, candidate);
    } else {
      final previous = bound.lower;
      bound.lower = previous == null ? candidate : hierarchy.commonType(previous, candidate);
    }
  }

  TypeUse? solutionAt(int index) => _bounds[index].solution;

  void applyTo(Map<String, TypeUse> substitutions) {
    for (final bound in _bounds) {
      if (bound.solution case final type?) {
        substitutions[bound.parameter.name.lexeme] = type;
      }
    }
  }

  Map<String, TypeUse> substitutions(Map<String, TypeUse> context) {
    final result = {...context};
    applyTo(result);
    return result;
  }
}

final class _Bounds {
  _Bounds(this.parameter);

  final TypeParameter parameter;
  TypeUse? lower;
  TypeUse? upper;

  TypeUse? get solution => lower ?? upper;
}
