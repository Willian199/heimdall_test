import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/parameters/list_extension.dart';
import 'package:heimdall_test/src/util/extension/type_use_extension.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

/// Resolves a field variable in the declaration and library that own it.
@internal
typedef VariableTypeResolver = TypeUse? Function(VariableDeclaration variable, CompilationUnitMember source, {ReferenceLibrary? library});

/// Inherited member signatures, including generic overrides and interfaces.
@internal
final class InheritedTypeResolver {
  /// Uses shared type lookup and delegates field initializer inference.
  InheritedTypeResolver(this.project, {required this.resolveVariable});

  /// Scoped type lookup for the owning snapshot.
  final HeimdallProject project;

  /// Field inference supplied by the expression resolver.
  final VariableTypeResolver resolveVariable;

  /// Finds a signature compatible with all inherited declarations.
  TypeUse? resolve(
    CompilationUnitMember source,
    String name, {
    MethodDeclaration? method,
    FormalParameter? parameter,
    ReferenceLibrary? library,
    Set<CompilationUnitMember>? visiting,
  }) {
    final active = visiting ?? <CompilationUnitMember>{};
    if (!active.add(source)) {
      return null;
    }
    final matches = <TypeUse>[];
    var concreteFound = false;
    try {
      for (final parent in project.typeSyntax.memberParentsOf(source)) {
        final isInterface = parent.parent is ImplementsClause || parent.parent is MixinOnClause;
        if (concreteFound && !isInterface) {
          continue;
        }
        final parentType = TypeUse.fromAnnotation(parent, source, library: library);
        final reference = parentType.referenceIn(project);
        if (reference == null) {
          continue;
        }
        final bindings = TypeAssignability.bindingsFor(parentType, reference);
        final candidate = _matchingMethod(reference.declaration, name, method);
        if (candidate != null) {
          _bindMethodParameters(bindings, candidate, method, source, library);
          final result = _methodType(reference, candidate, method, parameter, active);
          if (result != null) {
            matches.add(result.substitute(bindings));
            concreteFound |= !isInterface;
            continue;
          }
        }
        final inherited =
            _fieldType(reference, name, method)?.substitute(bindings) ??
            resolve(
              reference.declaration,
              name,
              method: method,
              parameter: parameter,
              library: reference.library,
              visiting: active,
            )?.substitute(bindings);
        if (inherited != null) {
          matches.add(inherited);
          concreteFound |= !isInterface;
        }
      }
      return _combinedType(matches, isParameter: parameter != null);
    } finally {
      active.remove(source);
    }
  }

  MethodDeclaration? _matchingMethod(CompilationUnitMember source, String name, MethodDeclaration? override) {
    for (final candidate in source.methods) {
      if (candidate.name.lexeme != name || candidate.isStatic) {
        continue;
      }
      if (override == null) {
        if (candidate.isGetter) {
          return candidate;
        }
      } else if (candidate.isGetter == override.isGetter && candidate.isSetter == override.isSetter) {
        return candidate;
      }
    }
    return null;
  }

  void _bindMethodParameters(
    Map<String, TypeUse> bindings,
    MethodDeclaration parent,
    MethodDeclaration? child,
    CompilationUnitMember source,
    ReferenceLibrary? library,
  ) {
    final parentFormals = parent.typeParameters?.typeParameters ?? <TypeParameter>[];
    final childFormals = child?.typeParameters?.typeParameters ?? <TypeParameter>[];
    for (var index = 0; index < parentFormals.length; index++) {
      final name = parentFormals[index].name.lexeme;
      bindings.remove(name);
      if (index < childFormals.length) {
        bindings[name] = TypeUse.forParameter(childFormals[index], source, const {}, library: library);
      }
    }
  }

  TypeUse? _methodType(
    ReferenceTypeDeclaration reference,
    MethodDeclaration candidate,
    MethodDeclaration? override,
    FormalParameter? parameter,
    Set<CompilationUnitMember> visiting,
  ) {
    final source = reference.declaration;
    if (parameter == null) {
      final annotation = candidate.returnType;
      if (annotation != null) {
        return TypeUse.fromAnnotation(annotation, source, library: reference.library);
      }
      return resolve(source, candidate.name.lexeme, method: candidate, library: reference.library, visiting: visiting);
    }
    final formals = candidate.parameters?.parameters ?? <FormalParameter>[];
    final inherited = formals.correspondingParameter(parameter, override!.parameters?.parameters ?? []);
    if (inherited == null) {
      return null;
    }
    final annotation = inherited.type;
    if (annotation != null) {
      return TypeUse.fromAnnotation(annotation, source, library: reference.library);
    }
    return resolve(source, candidate.name.lexeme, method: candidate, parameter: inherited, library: reference.library, visiting: visiting);
  }

  TypeUse? _fieldType(ReferenceTypeDeclaration reference, String name, MethodDeclaration? method) {
    if (method != null && !method.isGetter) {
      return null;
    }
    for (final field in reference.declaration.fields.where((field) => !field.isStatic)) {
      final variable = field.fields.variables.where((variable) => variable.name.lexeme == name).firstOrNull;
      if (variable != null) {
        return resolveVariable(variable, reference.declaration, library: reference.library);
      }
    }
    return null;
  }

  TypeUse? _combinedType(List<TypeUse> matches, {required bool isParameter}) {
    // Combined signatures use covariant returns and contravariant parameters.
    // Their meaning must not depend on the order of implemented interfaces.
    for (final candidate in matches) {
      final compatible = matches.every((other) {
        final actual = isParameter ? other : candidate;
        final expected = isParameter ? candidate : other;
        return TypeAssignability.isAssignableTypeUse(actual, expected, project, allowDynamicDowncast: false);
      });
      if (compatible) {
        return candidate;
      }
    }
    return null;
  }
}
