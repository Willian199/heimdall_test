import 'package:analyzer/dart/ast/ast.dart';
import 'package:heimdall_test/src/util/extension/type_annotation_extension.dart';

/// Written generic arguments retaining complete nested type signatures.
extension TypeArgumentListExtension on TypeArgumentList? {
  /// The argument list, or an empty string when no arguments were written.
  /// Returns `null` when an argument cannot be represented as a type name.
  String? get signatureTypeArguments {
    final list = this;
    if (list == null) {
      return '';
    }
    final names = list.arguments.map((type) => type.signatureTypeName).toList();
    if (names.contains(null)) {
      return null;
    }
    return '<${names.join(', ')}>';
  }
}
