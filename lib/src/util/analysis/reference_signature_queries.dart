import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/parameters/list_extension.dart';

/// Reads inherited signatures without turning consultation nodes into subjects.
/// Type arguments stay associated with the library where they were written.
final class ReferenceSignatureQueries {
  /// Reuses visibility and syntax, delegating annotation interpretation.
  ReferenceSignatureQueries(this._types, this._annotationStatus);

  final ReferenceTypeLookup _types;
  final DynamicStatus Function(TypeAnnotation?, ReferenceTypeDeclaration, DynamicStatus Function(String)) _annotationStatus;

  /// Returns null when no inherited method/getter/setter matches [method].
  DynamicStatus? inheritedSignature(
    ReferenceTypeDeclaration reference,
    List<DynamicStatus>? arguments,
    MethodDeclaration method,
    FormalParameter? parameter, {
    bool searchParents = true,
  }) => _signature(reference, arguments, method, parameter, {}, searchParents: searchParents);

  DynamicStatus? _signature(
    ReferenceTypeDeclaration reference,
    List<DynamicStatus>? arguments,
    MethodDeclaration method,
    FormalParameter? parameter,
    Set<ReferenceTypeDeclaration> visiting, {
    bool searchParents = true,
  }) {
    final declaration = reference.declaration;

    if (!visiting.add(reference)) {
      return null;
    }

    try {
      final binding = bindingsFor(reference, arguments);
      DynamicStatus annotation(TypeAnnotation? type) => _annotationStatus(type, reference, binding);

      if (declaration is GenericTypeAlias && declaration.type is NamedType) {
        return _through(declaration.type as NamedType, reference, method, parameter, annotation, visiting);
      }

      final own = reference.methods
          .where(
            (candidate) =>
                candidate.name.lexeme == method.name.lexeme &&
                !candidate.isStatic &&
                candidate.isGetter == method.isGetter &&
                candidate.isSetter == method.isSetter,
          )
          .firstOrNull;

      if (own != null) {
        FormalParameter? target;

        if (parameter != null) {
          final sourceParameters = method.parameters?.parameters ?? const <FormalParameter>[];
          final targetParameters = own.parameters?.parameters ?? const <FormalParameter>[];
          target = targetParameters.correspondingParameter(parameter, sourceParameters);

          if (target == null) {
            return DynamicStatus.unknown;
          }
        }

        final type = parameter == null ? own.returnType : target!.type;

        if (type != null) {
          final methodParameters = own.typeParameters?.typeParameters.map((parameter) => parameter.name.lexeme).toSet() ?? const <String>{};
          return _annotationStatus(type, reference, (name) => methodParameters.contains(name) ? DynamicStatus.known : binding(name));
        }

        if (parameter == null && (own.isSetter || own.isOperator && own.name.lexeme == '[]=')) {
          return DynamicStatus.known;
        }

        return _parents(reference, own, target, annotation, visiting) ?? DynamicStatus.dynamicType;
      }

      return searchParents ? _parents(reference, method, parameter, annotation, visiting) : null;
    } finally {
      visiting.remove(reference);
    }
  }

  DynamicStatus? _parents(
    ReferenceTypeDeclaration reference,
    MethodDeclaration method,
    FormalParameter? parameter,
    DynamicStatus Function(TypeAnnotation?) annotation,
    Set<ReferenceTypeDeclaration> visiting,
  ) {
    final matches = <DynamicStatus>[];
    var concreteFound = false;

    for (final parent in reference.memberLookupParentTypes) {
      final interface = parent.parent is ImplementsClause || parent.parent is MixinOnClause;

      if (concreteFound && !interface) {
        continue;
      }

      final status = _through(parent, reference, method, parameter, annotation, visiting);

      if (status != null) {
        matches.add(status);
        concreteFound |= !interface;
      }
    }

    if (parameter == null && matches.contains(DynamicStatus.known)) {
      return DynamicStatus.known;
    }

    return _combine(matches);
  }

  DynamicStatus? _through(
    NamedType type,
    ReferenceTypeDeclaration origin,
    MethodDeclaration method,
    FormalParameter? parameter,
    DynamicStatus Function(TypeAnnotation?) annotation,
    Set<ReferenceTypeDeclaration> visiting,
  ) {
    final arguments = type.typeArguments?.arguments.map(annotation).toList();
    final matches = <DynamicStatus>[
      for (final reference in _types.inLibrary(origin.library!, type.name.lexeme, prefix: type.importPrefix?.name.lexeme))
        ?_signature(reference, arguments, method, parameter, visiting, searchParents: type.parent is! WithClause),
    ];
    return _combine(matches);
  }

  /// Binds written arguments or recursively evaluated default bounds by name.
  /// Each call owns its bindings; no rule-specific inference state is cached.
  DynamicStatus Function(String) bindingsFor(ReferenceTypeDeclaration reference, List<DynamicStatus>? arguments) {
    final parameters = reference.declaredTypeParameters;
    final bindings = <String, DynamicStatus>{};
    final evaluating = <String>{};
    DynamicStatus binding(String name) {
      if (bindings[name] case final status?) {
        return status;
      }

      final parameter = parameters.where((parameter) => parameter.name.lexeme == name).firstOrNull;

      if (parameter == null || !evaluating.add(name)) {
        return DynamicStatus.unknown;
      }

      final status = parameter.bound == null ? DynamicStatus.dynamicType : _annotationStatus(parameter.bound, reference, binding);
      evaluating.remove(name);
      return bindings[name] = status;
    }

    if (arguments != null) {
      for (var i = 0; i < parameters.length; i++) {
        bindings[parameters[i].name.lexeme] = i < arguments.length ? arguments[i] : DynamicStatus.unknown;
      }
    }

    return binding;
  }

  DynamicStatus? _combine(List<DynamicStatus> matches) {
    if (matches.isEmpty) {
      return null;
    }

    if (matches.contains(DynamicStatus.dynamicType)) {
      return DynamicStatus.dynamicType;
    }

    return matches.contains(DynamicStatus.unknown) ? DynamicStatus.unknown : DynamicStatus.known;
  }
}
