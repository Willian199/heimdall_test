import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

/// Scoped queries and substitutions for instantiated static types.
@internal
extension TypeUseExtension on TypeUse {
  /// Resolves the unique declaration visible from this type's original scope.
  ReferenceTypeDeclaration? referenceIn(HeimdallProject project) => TypeAssignability.referenceFor(this, project);

  /// Expands aliases while retaining the source of every substituted argument.
  TypeUse expandedIn(HeimdallProject project) {
    final visiting = <CompilationUnitMember>{};
    var current = this;
    while (true) {
      final reference = current.referenceIn(project);
      final declaration = reference?.declaration;
      if (declaration is! GenericTypeAlias || !visiting.add(declaration)) {
        return current;
      }
      final bindings = TypeAssignability.bindingsFor(current, reference!);
      final expanded = TypeUse.fromAnnotation(declaration.type, declaration, library: reference.library).substitute(bindings);
      current = expanded.withNullability(current.nullable || declaration.type.question != null);
    }
  }

  /// Checks resolved SDK identity rather than matching a project homonym.
  bool isSdkType(HeimdallProject project, String name, {String libraryUri = 'dart:core'}) {
    final reference = referenceIn(project);
    return reference?.library?.uri == libraryUri && reference?.declaration.name == name;
  }

  /// The SDK numeric name, or null for nonnumeric and unresolved types.
  String? numericTypeName(HeimdallProject project) {
    for (final name in const ['int', 'double', 'num']) {
      if (isSdkType(project, name)) {
        return name;
      }
    }
    return null;
  }

  /// Resolves a named or positional record field in its original namespace.
  TypeUse? recordComponent(String name) {
    final shape = annotation;
    if (shape is! RecordTypeAnnotation) {
      return null;
    }
    final index = name.startsWith(r'$') ? int.tryParse(name.substring(1)) : null;
    final TypeAnnotation? component;
    if (index == null) {
      component = shape.namedFields?.fields.where((field) => field.name.lexeme == name).firstOrNull?.type;
    } else if (index > 0 && index <= shape.positionalFields.length) {
      component = shape.positionalFields[index - 1].type;
    } else {
      return null;
    }
    if (component == null) {
      return null;
    }
    return TypeUse.fromAnnotation(component, source, library: library).substitute(bindings);
  }

  /// Instantiates only the invoked function's binders, preserving other scopes.
  TypeUse instantiateReturn(Set<TypeParameter> formals, Map<String, TypeUse> substitutions) {
    if (parameter != null && formals.contains(parameter)) {
      final value = substitutions[parameter!.name.lexeme];
      if (value != null) {
        return value.withNullability(value.nullable || nullable);
      }
    }
    return TypeUse(
      name,
      arguments.map((argument) => argument.instantiateReturn(formals, substitutions)).toList(),
      nullable,
      source,
      annotation: annotation,
      bindings: bindings.map((name, value) => MapEntry(name, value.instantiateReturn(formals, substitutions))),
      parameter: parameter,
      library: library,
      function: function,
    ).substitute(substitutions);
  }
}
