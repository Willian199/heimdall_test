import 'package:analyzer/dart/ast/ast.dart';
import 'package:heimdall_test/src/util/extension/type_annotation_extension.dart';

/// Shared queries for [RecordTypeAnnotation] nodes.
extension RecordTypeAnnotationExtension on RecordTypeAnnotation {
  /// The full type name, including generic arguments and nullability.
  String? get typeName => _name(preserveFunctionSignatures: false);

  /// The record type retaining complete function shapes in nested components.
  String? get signatureTypeName => _name(preserveFunctionSignatures: true);

  String? _name({required bool preserveFunctionSignatures}) {
    String? nameOf(TypeAnnotation type) => preserveFunctionSignatures ? type.signatureTypeName : type.typeName;
    final positional = <String>[];
    for (final field in positionalFields) {
      final name = nameOf(field.type);
      if (name == null) {
        return null;
      }
      positional.add(name);
    }
    final named = <String>[];
    for (final field in namedFields?.fields ?? <RecordTypeAnnotationNamedField>[]) {
      final name = nameOf(field.type);
      if (name == null) {
        return null;
      }
      named.add('$name ${field.name.lexeme}');
    }
    final fields = <String>[...positional, if (named.isNotEmpty) '{${named.join(', ')}}'];
    final comma = positional.length == 1 && named.isEmpty ? ',' : '';
    return '(${fields.join(', ')}$comma)${question == null ? '' : '?'}';
  }
}
