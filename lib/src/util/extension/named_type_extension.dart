import 'package:analyzer/dart/ast/ast.dart';
import 'package:heimdall_test/src/util/extension/type_argument_list_extension.dart';

/// Shared queries for [NamedType] nodes.
extension NamedTypeExtension on NamedType {
  /// The optionally prefixed name, without generic arguments or nullability.
  String get referenceName {
    final prefix = importPrefix?.name.lexeme;
    return prefix == null ? name.lexeme : '$prefix.${name.lexeme}';
  }

  /// The full type name, including generic arguments and nullability.
  String? get typeName {
    final arguments = typeArguments.signatureTypeArguments;
    return arguments == null ? null : '$referenceName$arguments${question == null ? '' : '?'}';
  }
}
