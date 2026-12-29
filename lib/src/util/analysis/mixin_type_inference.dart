import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/analysis/type_relations.dart';

/// A type argument together with its namespace and hierarchy substitutions.
/// A null [type] represents an omitted, unbounded argument (`dynamic`).
final class MixinTypeArgument {
  /// Preserves syntax ownership while carrying substitutions across type edges.
  const MixinTypeArgument(this.type, this.origin, [this.bindings = const {}]);

  /// Original annotation; nodes are never reparented or resolved in another file.
  final TypeAnnotation? type;

  /// Namespace in which [type] was written, including consultation libraries.
  final ReferenceTypeDeclaration origin;

  /// Instantiated parameters; null values indicate unavailable type information.
  final Map<TypeParameter, MixinTypeArgument?> bindings;
}

/// Discovers omitted mixin arguments from `on` constraints and prior supertypes.
/// Uses the same visibility and reference allowlists as signature type lookup.
final class MixinTypeInference {
  /// Reuses the snapshot's scoped type lookup and stateless lexical/hierarchy queries.
  MixinTypeInference(this._project);

  final HeimdallProject _project;
  ReferenceTypeLookup get _types => _project.referenceTypes;

  TypeParameter? _parameter(MixinTypeArgument use) {
    final type = use.type;
    if (type is! NamedType || type.importPrefix != null || type.typeArguments != null) {
      return null;
    }
    return type.lexicalTypeParameter ?? use.origin.declaration.declaredTypeParameterNamed(type.name.lexeme);
  }

  Map<String, MixinTypeArgument>? _fields(MixinTypeArgument use, ReferenceTypeDeclaration? reference, Set<ReferenceTypeDeclaration> active) {
    final declaration = reference?.declaration;
    if (declaration is FunctionTypeAlias) {
      final bindings = _arguments(use, reference!, active);
      return _MixinSyntax._functionFields(
        declaration.returnType,
        declaration.parameters,
      ).map((key, value) => MapEntry(key, MixinTypeArgument(value, reference, bindings)));
    }
    return _MixinSyntax._structuralFields(use.type)?.map((key, value) => MapEntry(key, MixinTypeArgument(value, use.origin, use.bindings)));
  }

  /// Distinguishes a dynamic argument from a type that only contains dynamic.
  /// Substitutions and aliases retain their declaration's lexical namespace.
  bool? isDynamic(MixinTypeArgument? argument, Map<TypeParameter, bool?> bindings) {
    final use = _expandAliases(argument, {});

    if (use == null) {
      return null;
    }

    final parameter = _parameter(use);

    if (parameter != null) {
      return bindings[parameter];
    }

    final type = use.type;
    return type == null || type is NamedType && type.importPrefix == null && type.name.lexeme == 'dynamic';
  }

  /// Returns arguments for a raw `with` application, in declaration order.
  /// Null entries are conservative unknowns, distinct from default `dynamic`.
  List<MixinTypeArgument?> argumentsFor(NamedType application, ReferenceTypeDeclaration origin, ReferenceTypeDeclaration declaration) {
    final use = MixinTypeArgument(application, origin);
    final bindings = _arguments(use, declaration, {});
    return [for (final parameter in declaration.declaredTypeParameters) bindings[parameter]];
  }

  List<ReferenceTypeDeclaration> _visible(MixinTypeArgument use) {
    final type = use.type;

    if (type is! NamedType || _parameter(use) != null) {
      return const [];
    }

    final library = use.origin.library;
    return library == null
        ? _types.visible(use.origin.declaration, type.name.lexeme, prefix: type.importPrefix?.name.lexeme)
        : _types.inLibrary(library, type.name.lexeme, prefix: type.importPrefix?.name.lexeme);
  }

  Map<TypeParameter, MixinTypeArgument?> _arguments(
    MixinTypeArgument use,
    ReferenceTypeDeclaration reference,
    Set<ReferenceTypeDeclaration> active,
  ) {
    final declaration = reference.declaration;
    final parameters = reference.declaredTypeParameters;
    final type = use.type;
    final explicit = type is NamedType ? type.typeArguments?.arguments : null;
    final bindings = <TypeParameter, MixinTypeArgument?>{};

    if (explicit != null) {
      for (var i = 0; i < parameters.length; i++) {
        bindings[parameters[i]] = i < explicit.length ? MixinTypeArgument(explicit[i], use.origin, use.bindings) : null;
      }
    } else if (declaration is MixinDeclaration && parameters.isNotEmpty && type?.parent is WithClause) {
      if (!active.add(reference)) {
        return {for (final parameter in parameters) parameter: null};
      }

      try {
        final predecessors = _predecessors(use).toList();
        final parameterSet = parameters.toSet();

        for (final type in declaration.onClause?.superclassConstraints ?? <NamedType>[]) {
          final constraint = MixinTypeArgument(type, reference);
          var matched = false;

          for (final predecessor in predecessors) {
            final inferred = {...bindings};

            if (_match(predecessor, constraint, parameterSet, inferred, active, {})) {
              bindings.addAll(inferred);
              matched = true;
              break;
            }
          }

          if (!matched) {
            // Missing sources or unsupported shapes cannot prove dynamic.
            for (final parameter in _usedParameters(constraint, {})) {
              if (parameters.contains(parameter)) {
                bindings.putIfAbsent(parameter, () => null);
              }
            }
          }
        }
      } finally {
        active.remove(reference);
      }
    }

    for (final parameter in parameters) {
      if (!bindings.containsKey(parameter)) {
        bindings[parameter] = MixinTypeArgument(parameter.bound, reference, bindings);
      }
    }

    return bindings;
  }

  Iterable<MixinTypeArgument> _predecessors(MixinTypeArgument use) sync* {
    final clause = use.type?.parent;
    final owner = clause?.parent;
    final superclass = switch (owner) {
      ClassDeclaration() => owner.extendsClause?.superclass,
      ClassTypeAlias() => owner.superclass,
      _ => null,
    };

    if (superclass != null) {
      yield MixinTypeArgument(superclass, use.origin, use.bindings);
    }

    if (clause is WithClause) {
      for (final mixin in clause.mixinTypes) {
        if (identical(mixin, use.type)) {
          break;
        }

        yield MixinTypeArgument(mixin, use.origin, use.bindings);
      }
    }
  }

  MixinTypeArgument? _substitute(MixinTypeArgument? use) {
    var current = use;
    final seen = <TypeParameter>{};

    while (current != null) {
      final parameter = _parameter(current);

      if (parameter == null || !current.bindings.containsKey(parameter)) {
        return current;
      }

      if (!seen.add(parameter)) {
        return null;
      }

      current = current.bindings[parameter];
    }

    return null;
  }

  MixinTypeArgument? _expandAliases(MixinTypeArgument? argument, Set<ReferenceTypeDeclaration> active) {
    var use = _substitute(argument);
    final seen = <Object>{};

    while (use != null) {
      final declarations = _visible(use);

      if (declarations.length != 1 || declarations.single.declaration is! GenericTypeAlias && declarations.single.declaration is! FunctionTypeAlias) {
        return use;
      }

      if (!seen.add(use.origin.library?.syntaxIdentity(use.type!) ?? use.type!)) {
        return null;
      }

      final reference = declarations.single;
      if (!TypeRelations.acyclicAliasDefinition(reference, _project, {})) {
        return null;
      }
      // A legacy typedef has a formal list and a return annotation, but no
      // enclosing function annotation. Keep its use for argument substitution.
      final alias = reference.declaration;
      if (alias is! GenericTypeAlias) {
        return use;
      }
      use = _substitute(MixinTypeArgument(alias.type, reference, _arguments(use, reference, active)));
    }

    return null;
  }

  Iterable<TypeParameter> _usedParameters(MixinTypeArgument? argument, Set<TypeParameter> seen) sync* {
    final use = _substitute(argument);

    if (use == null) {
      return;
    }

    final parameter = _parameter(use);

    if (parameter != null && seen.add(parameter)) {
      yield parameter;
    }

    for (final child in use.type?.childEntities.whereType<AstNode>() ?? <AstNode>[]) {
      if (child is TypeAnnotation) {
        yield* _usedParameters(MixinTypeArgument(child, use.origin, use.bindings), seen);
      } else {
        for (final type in _MixinSyntax._annotations(child)) {
          yield* _usedParameters(MixinTypeArgument(type, use.origin, use.bindings), seen);
        }
      }
    }
  }

  bool _match(
    MixinTypeArgument? valueArgument,
    MixinTypeArgument? patternArgument,
    Set<TypeParameter> parameters,
    Map<TypeParameter, MixinTypeArgument?> inferred,
    Set<ReferenceTypeDeclaration> active,
    Set<ReferenceTypeDeclaration> hierarchy,
  ) {
    final actual = _expandAliases(valueArgument, active);
    final expected = _expandAliases(patternArgument, active);

    if (actual == null || expected == null) {
      return false;
    }

    final parameter = _parameter(expected);

    if (parameter != null && parameters.contains(parameter)) {
      // Valid mixin constraints determine each parameter consistently.
      final type = actual.type;
      final topType =
          type is NamedType &&
          type.question != null &&
          type.name.lexeme == 'Object' &&
          _visible(actual).any((reference) => reference.library?.uri == 'dart:core');
      inferred[parameter] = topType ? MixinTypeArgument(null, actual.origin) : actual;
      return true;
    }

    if (!_usedParameters(expected, {}).any(parameters.contains)) {
      return true;
    }

    final value = actual.type;
    final pattern = expected.type;
    final candidates = _visible(actual);
    final targets = _visible(expected);
    final values = _fields(actual, candidates.singleOrNull, active);
    final patterns = _fields(expected, targets.singleOrNull, active);

    if (values != null && patterns != null && (value is RecordTypeAnnotation) == (pattern is RecordTypeAnnotation)) {
      return values.length == patterns.length &&
          patterns.entries.every(
            (entry) =>
                values.containsKey(entry.key) &&
                _match(
                  values[entry.key],
                  entry.value,
                  parameters,
                  inferred,
                  active,
                  {...hierarchy},
                ),
          );
    }

    if (value is! NamedType || pattern is! NamedType) {
      return false;
    }

    if (targets.length != 1) {
      return false;
    }

    final target = targets.single;

    if (candidates.length != 1) {
      return false;
    }

    final source = candidates.single;

    if (hierarchy.contains(source)) {
      return false;
    }

    final arguments = _arguments(actual, source, active);

    if (source == target) {
      final patternArguments = pattern.typeArguments?.arguments ?? <TypeAnnotation>[];

      if (patternArguments.isEmpty) {
        return true;
      }

      final valueParameters = source.declaredTypeParameters;

      if (valueParameters.length != patternArguments.length) {
        return false;
      }

      for (var i = 0; i < patternArguments.length; i++) {
        if (!_match(
          arguments[valueParameters[i]],
          MixinTypeArgument(patternArguments[i], expected.origin, expected.bindings),
          parameters,
          inferred,
          active,
          {...hierarchy},
        )) {
          return false;
        }
      }

      return true;
    }

    for (final parent in source.declaredParentTypes) {
      final attempt = {...inferred};

      if (_match(
        MixinTypeArgument(parent, source, arguments),
        expected,
        parameters,
        attempt,
        active,
        {...hierarchy, source},
      )) {
        inferred.addAll(attempt);
        return true;
      }
    }

    return false;
  }
}

/// Stateless source operations; no computed result is retained.
abstract final class _MixinSyntax {
  static Map<String, TypeAnnotation?>? _structuralFields(TypeAnnotation? type) {
    if (type is RecordTypeAnnotation) {
      return {
        for (var i = 0; i < type.positionalFields.length; i++) '$i': type.positionalFields[i].type,
        for (final field in type.namedFields?.fields ?? <RecordTypeAnnotationNamedField>[]) field.name.lexeme: field.type,
      };
    }

    return type is GenericFunctionType ? _functionFields(type.returnType, type.parameters) : null;
  }

  static Map<String, TypeAnnotation?> _functionFields(TypeAnnotation? returns, FormalParameterList parameters) {
    var position = 0;
    return {
      'return': returns,
      for (final parameter in parameters.parameters)
        parameter.isNamed ? 'named:${parameter.name?.lexeme}' : '${position++}': parameter.functionTypedSuffix == null ? parameter.type : null,
    };
  }

  static Iterable<TypeAnnotation> _annotations(AstNode node) sync* {
    if (node is TypeAnnotation) {
      yield node;
    } else {
      for (final child in node.childEntities.whereType<AstNode>()) {
        yield* _MixinSyntax._annotations(child);
      }
    }
  }
}
