import 'package:analyzer/dart/ast/ast.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';
import 'package:heimdall_test/src/util/extension/type_argument_list_extension.dart';

/// Type-name queries for annotation syntax, retaining written generic arguments.
extension AnnotationExtension on Annotation {
  /// Matches the annotation name and any generic arguments supplied in [expected].
  bool hasTypeName(String expected, {required bool strictNullability}) {
    final arguments = typeArguments.signatureTypeArguments;
    if (arguments == null) {
      return false;
    }
    final actual = '${name.name}$arguments';
    return actual.matchesTypeName(expected, strictNullability: strictNullability);
  }
}
