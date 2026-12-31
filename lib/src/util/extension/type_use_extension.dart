import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

/// Scoped queries and substitutions for instantiated static types.
@internal
extension TypeUseExtension on TypeUse {
  /// Enumerates binder identities in the substituted type without looking up
  /// declarations. A callback's own T is distinct from an enclosing T.
  Iterable<TypeParameter> get referencedParameters sync* {
    if (function case final signature?) {
      yield* signature.returnType.referencedParameters;
      for (final input in signature.inputs) {
        yield* input.type.referencedParameters;
      }
      for (final binder in signature.binders) {
        if (binder.bound case final bound?) {
          yield* bound.referencedParameters;
        }
      }
    } else if (recordShape case final shape?) {
      for (final field in shape.positional.followedBy(shape.named.values)) {
        yield* field.referencedParameters;
      }
    } else if (arguments.isNotEmpty) {
      for (final argument in arguments) {
        yield* argument.referencedParameters;
      }
    } else if (lexicalParameter case final formal?) {
      yield formal;
    }
  }

  /// Resolves the unique declaration visible from this type's original scope.
  ReferenceTypeDeclaration? referenceIn(HeimdallProject project) => TypeAssignability.referenceFor(this, project);

  /// Expands aliases while retaining the source of every substituted argument.
  TypeUse expandedIn(HeimdallProject project) {
    return TypeAssignability.expandAliases(this, project) ?? this;
  }

  /// Checks resolved SDK identity rather than matching a project homonym.
  bool isSdkType(HeimdallProject project, String name, {String libraryUri = 'dart:core'}) {
    final reference = referenceIn(project);
    return reference?.library?.uri == libraryUri && reference?.declaration.name == name;
  }

  /// The SDK numeric name, or null for nonnumeric and unresolved types.
  String? numericTypeName(HeimdallProject project) {
    final reference = referenceIn(project);

    if (reference?.library?.uri != 'dart:core') {
      return null;
    }

    final name = reference!.declaration.name;

    return switch (name) {
      'int' || 'double' || 'num' => name,
      _ => null,
    };
  }

  /// Pairs fields in the left record's order. Named fields can appear in
  /// different orders, and positional labels do not participate in the shape.
  List<(String?, TypeUse, TypeUse)>? recordFieldsWith(TypeUse other) {
    final left = recordShape;
    final right = other.recordShape;
    if (left == null ||
        right == null ||
        left.positional.length != right.positional.length ||
        left.named.length != right.named.length ||
        !left.named.keys.every(right.named.containsKey)) {
      return null;
    }
    return [
      for (final (i, field) in left.positional.indexed) (null, field, right.positional[i]),
      for (final field in left.named.entries) (field.key, field.value, right.named[field.key]!),
    ];
  }

  /// Resolves a named or positional record field in its original namespace.
  TypeUse? recordComponent(String name) {
    final shape = recordShape;
    if (shape == null) {
      return null;
    }
    final index = name.startsWith(r'$') ? int.tryParse(name.substring(1)) : null;
    if (index != null && index > 0 && index <= shape.positional.length) {
      return shape.positional[index - 1];
    }
    return shape.named[name];
  }

  /// Instantiates only the invoked function's binders, preserving other scopes.
  TypeUse instantiateReturn(Set<TypeParameter> formals, Map<String, TypeUse> substitutions) {
    if (parameter != null && formals.contains(parameter)) {
      final value = substitutions[parameter!.name.lexeme];
      if (value != null) {
        return excludesNull ? value.withoutNull() : value.withNullability(nullable: value.nullable || nullable);
      }
    }
    final local = function?.binders;
    final visible = local == null ? substitutions : ({...substitutions}..removeWhere((name, _) => local.any((binder) => binder.name == name)));
    if (!isStructural && arguments.isEmpty) {
      return substitute(substitutions: visible);
    }
    return mapComponents(
      transform: (type) => type.instantiateReturn(formals, visible),
      context: bindings.map((name, type) => MapEntry(name, type.instantiateReturn(formals, visible))),
    );
  }
}
