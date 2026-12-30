import 'package:collection/collection.dart';
import 'package:heimdall_test/src/core.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

/// Tracks vertices in a single search for one target. Each incoming edge
/// still gets its own spelling, alias and package checks before expansion.
@internal
final class HierarchyTraversal {
  Set<_Vertex>? _visited;

  /// Linear chains need only the caller's active recursion guard. After a
  /// fork, expand each vertex once without retaining any comparison result.
  bool expand(ReferenceTypeDeclaration reference, TypeUse type) {
    final parents = reference.declaredParentTypes;
    if (parents.isEmpty) {
      return false;
    }
    if (_visited == null && parents.length == 1) {
      return true;
    }
    return (_visited ??= {}).add(_Vertex(reference, type.nullable, type.arguments));
  }
}

// Two arguments with identical text can originate in different libraries or
// refer to different lexical type parameters.
@immutable
final class _Vertex {
  _Vertex(this.reference, this.nullable, List<TypeUse> arguments)
    : arguments = arguments.isEmpty ? const [] : [for (final argument in arguments) _identity(argument)];

  static const _arguments = DeepCollectionEquality();
  final ReferenceTypeDeclaration reference;
  final bool nullable;
  final List<Object> arguments;

  static Object _identity(TypeUse type) {
    if (type.isStructural || type.bindings.isNotEmpty || type.isQuery) {
      return type;
    }
    final syntax = type.annotation;
    final parameter = type.parameter ?? (syntax is NamedType ? syntax.lexicalTypeParameter : null);
    // Written nominal names share a unit namespace. Lexical parameters and
    // substituted arguments still carry their own, possibly different, scopes.
    final scope = syntax is NamedType ? type.source.parent ?? type.source : type.source;
    final head = (scope, type.library, parameter, type.name, type.nullable, type.excludesNull);
    return type.arguments.isEmpty ? head : [head, for (final argument in type.arguments) _identity(argument)];
  }

  @override
  bool operator ==(Object other) =>
      other is _Vertex && other.reference == reference && other.nullable == nullable && _arguments.equals(other.arguments, arguments);

  @override
  int get hashCode => Object.hash(reference, nullable, _arguments.hash(arguments));
}
