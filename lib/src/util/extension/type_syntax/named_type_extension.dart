import 'package:analyzer/dart/ast/ast.dart';
import 'package:heimdall_test/src/util/extension/type_syntax/ast_node_extension.dart';

/// Pure lexical queries for a written type annotation.
extension NamedTypeSyntaxExtension on NamedType {
  /// The nearest enclosing generic parameter referenced by this annotation.
  ///
  /// Uses the original AST parent chain, searching from inner to outer scopes
  /// so method parameters can shadow class parameters. Returns null for prefixed
  /// types and names that are not lexical generic parameters. Does not resolve
  /// imports, infer bindings or retain state on the node.
  TypeParameter? get lexicalTypeParameter {
    if (importPrefix != null) {
      return null;
    }
    for (var scope = parent; scope != null; scope = scope.parent) {
      final parameter = scope.declaredTypeParameterNamed(name.lexeme);
      if (parameter != null) {
        return parameter;
      }
    }
    return null;
  }
}
