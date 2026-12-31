import 'package:analyzer/dart/ast/ast.dart';
import 'package:heimdall_test/src/util/analysis/function_type_syntax.dart';
import 'package:heimdall_test/src/util/analysis/type_parameter_substitution.dart';
import 'package:heimdall_test/src/util/extension/named_type_extension.dart';
import 'package:heimdall_test/src/util/extension/record_type_annotation_extension.dart';

/// Shared queries for [TypeAnnotation] nodes.
extension TypeAnnotationExtension on TypeAnnotation? {
  /// The written type shape used inside generic arguments, retaining function
  /// signatures instead of collapsing every callback to `Function`.
  String? get signatureTypeName => switch (this) {
    final GenericFunctionType type => TypeParameterSubstitutionProcessor.substituteTypeParameters(type, const {}),
    final RecordTypeAnnotation type => type.signatureTypeName,
    _ => typeName,
  };

  /// The type name assembled from AST nodes, including generic arguments.
  String? get typeName => switch (this) {
    final NamedType type => type.typeName,
    final GenericFunctionType type => FunctionTypeSyntax.name(nullable: type.question != null),
    final RecordTypeAnnotation type => type.typeName,
    _ => null,
  };
}
