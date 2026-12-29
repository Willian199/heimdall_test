import 'package:analyzer/dart/ast/ast.dart';
import 'package:heimdall_test/src/util/extension/extension_type_declaration_extension.dart';

/// Pure queries for generic parameters written directly on an AST node.
extension AstNodeTypeSyntaxExtension on AstNode {
  /// Generic parameters declared by this node, in source order.
  ///
  /// Excludes enclosing scopes and inferred bindings. Works on imported and
  /// consultation nodes without a project. Returns an unmodifiable list, or an
  /// empty list when this node does not declare generic parameters.
  List<TypeParameter> get declaredTypeParameters {
    final parameters = _AstNodeExtensionSyntax._typeParameterListOf(this)?.typeParameters;
    return parameters == null || parameters.isEmpty ? const [] : List.unmodifiable(parameters);
  }

  /// Finds [name] in this node's own generic parameter list.
  ///
  /// [name] is an exact, unqualified identifier. Returns null if it is absent;
  /// enclosing scopes and bounds are not searched. The result is the original
  /// analyzer node and no lookup state is retained.
  TypeParameter? declaredTypeParameterNamed(String name) =>
      _AstNodeExtensionSyntax._typeParameterListOf(this)?.typeParameters.where((parameter) => parameter.name.lexeme == name).firstOrNull;
}

/// Stateless source operations; no computed result is retained.
abstract final class _AstNodeExtensionSyntax {
  static TypeParameterList? _typeParameterListOf(AstNode node) => switch (node) {
    ClassDeclaration(:final namePart) => namePart.typeParameters,
    EnumDeclaration(:final namePart) => namePart.typeParameters,
    ExtensionTypeDeclaration(:final extensionTypePrimaryConstructor) => extensionTypePrimaryConstructor.typeParameters,
    FunctionDeclaration(:final functionExpression) => functionExpression.typeParameters,
    _ => node.childEntities.whereType<TypeParameterList>().firstOrNull,
  };
}
