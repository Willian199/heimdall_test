import 'package:analyzer/dart/ast/ast.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/analysis/function_type_syntax.dart';
import 'package:heimdall_test/src/util/extension/type_annotation_extension.dart';

/// Shared queries for [FormalParameter] nodes.
extension FormalParameterExtension on FormalParameter {
  /// Written parameter type, falling back to a field formal's field annotation.
  TypeAnnotation? inferenceAnnotation(CompilationUnitMember source, {HeimdallDeclaration? owner}) {
    if (type != null || this is! FieldFormalParameter) {
      return type;
    }

    for (final field in owner?.fields ?? source.fields) {
      if (field.fields.variables.any((variable) => variable.name.lexeme == name?.lexeme)) {
        return field.fields.type;
      }
    }

    return null;
  }

  /// The declared type name, including legacy function parameter syntax.
  ///
  /// Returns `null` when the type is omitted and must be inferred.
  String? get declaredTypeName {
    final suffix = functionTypedSuffix;
    return suffix == null ? type.typeName : FunctionTypeSyntax.name(nullable: suffix.question != null);
  }

  /// Whether [parameterName] names a positional or required named parameter.
  ///
  /// Optional positional parameters match; optional named parameters do not.
  bool matchesPositionalOrRequiredNamedParameter(String parameterName) => name?.lexeme == parameterName && (isPositional || isRequiredNamed);
}
