import 'package:analyzer/dart/ast/ast.dart';
import 'package:heimdall_test/src/util/extension/type_syntax/compilation_unit_member_extension.dart';
import 'package:heimdall_test/src/util/extension/type_syntax/named_type_extension.dart';

/// Memoizes repeated lexical and hierarchy queries for one project snapshot.
///
/// Syntax operations live in AST extensions. This object only retains results
/// that avoid repeated ancestor walks and hierarchy collection, including for
/// consultation nodes. Inferred types, bindings and rule options remain local
/// to the evaluating rule; there is no global or node-attached state.
final class TypeSyntaxCache {
  /// Creates an empty cache, owned by one imported project.
  TypeSyntaxCache();

  final _lexicalParameters = Map<NamedType, TypeParameter?>.identity();
  final _parents = Map<CompilationUnitMember, List<NamedType>>.identity();
  final _memberParents = Map<CompilationUnitMember, List<NamedType>>.identity();

  /// Reuses the lexical parameter lookup for the original [type] annotation.
  /// Caches misses too. The AST parent chain must remain unchanged in this snapshot.
  TypeParameter? parameterOf(NamedType type) => _lexicalParameters.putIfAbsent(type, () => type.lexicalTypeParameter);

  /// Reuses [declaration]'s written parent types in declaration order.
  /// Returns an unmodifiable list, without resolving or substituting those types.
  List<NamedType> parentsOf(CompilationUnitMember declaration) => _parents.putIfAbsent(declaration, () => declaration.declaredParentTypes);

  /// Reuses [declaration]'s written parent types in member lookup order.
  /// This preserves last-mixin precedence over the superclass and interfaces.
  List<NamedType> memberParentsOf(CompilationUnitMember declaration) =>
      _memberParents.putIfAbsent(declaration, () => declaration.memberLookupParentTypes);
}
