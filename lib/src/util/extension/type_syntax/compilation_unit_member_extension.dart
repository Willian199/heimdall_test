import 'package:analyzer/dart/ast/ast.dart';

/// Pure queries over the hierarchy types written on a declaration.
extension CompilationUnitMemberTypeSyntaxExtension on CompilationUnitMember {
  /// Written superclass, mixin, interface and `on` constraint types.
  ///
  /// Preserves declaration order for type matching and includes the superclass
  /// of named mixin applications. Returns unmodifiable original AST nodes;
  /// implicit `Object` inheritance and inferred arguments are not synthesized.
  List<NamedType> get declaredParentTypes => List.unmodifiable([
    if (this is ClassTypeAlias) (this as ClassTypeAlias).superclass,
    for (final clause in childEntities.whereType<AstNode>())
      if (clause is ExtendsClause || clause is ImplementsClause || clause is WithClause || clause is MixinOnClause)
        ...clause.childEntities.whereType<NamedType>(),
  ]);

  /// Written parent types in member lookup order.
  ///
  /// Last-applied mixins precede the superclass, followed by interfaces and `on`
  /// constraints. This intentionally differs from [declaredParentTypes]. The
  /// returned list is unmodifiable and contains no resolved or substituted types.
  List<NamedType> get memberLookupParentTypes {
    final clauses = childEntities.whereType<AstNode>().toList();
    return List.unmodifiable([
      for (final clause in clauses.whereType<WithClause>()) ...clause.mixinTypes.reversed,
      for (final clause in clauses.whereType<ExtendsClause>()) clause.superclass,
      if (this is ClassTypeAlias) (this as ClassTypeAlias).superclass,
      for (final clause in clauses)
        if (clause is ImplementsClause || clause is MixinOnClause) ...clause.childEntities.whereType<NamedType>(),
    ]);
  }
}
