import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/analysis/type_name_query.dart';
import 'package:heimdall_test/src/util/analysis/written_type.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';

/// Textual projections of the snapshot's shared static type resolution.
extension MemberTypeQueries on HeimdallMember {
  TypeAnnotation? get _writtenType => switch (node) {
    FieldDeclaration(:final fields) => fields.type,
    MethodDeclaration(:final returnType) => returnType,
    _ => null,
  };

  /// Tests declared or inferred types, with optional ancestor traversal.
  bool signatureTypeMatches(
    HeimdallProject project,
    bool Function(String) test, {
    required bool field,
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    if (field ? node is! FieldDeclaration : node is! MethodDeclaration) {
      return false;
    }
    if (resolution == TypeResolution.textual) {
      final written = _writtenType;
      return written != null && test(written.toSource());
    }
    final types = project.staticTypes;
    final actual = field ? types.field(this) : types.returnType(node, owner: owner);
    return TypeNameQuery(project, resolution, fromPackage).matchesSignature(actual, test);
  }

  /// Compares the signature itself in direct mode, or any compatible ancestor.
  bool signatureAssignableTo(
    HeimdallProject project,
    String expected, {
    required bool field,
    required TypeResolution resolution,
    required bool allowDynamicDowncast,
    String? fromPackage,
  }) {
    if (field ? node is! FieldDeclaration : node is! MethodDeclaration) {
      return false;
    }
    if (resolution == TypeResolution.textual) {
      return WrittenType(expected, fromPackage: fromPackage).matchesAnnotation(_writtenType);
    }
    final types = project.staticTypes;
    final actual = field ? types.field(this) : types.returnType(node, owner: owner);
    return actual != null &&
        TypeAssignability.isAssignableTypeUse(
          actual,
          TypeUse.query(text: expected, source: owner.node),
          project,
          resolution: resolution,
          fromPackage: fromPackage,
          allowDynamicDowncast: allowDynamicDowncast,
        );
  }

  /// Written or inferred field type, or null for unknown/non-field members.
  String? resolvedFieldTypeName(HeimdallProject project, {String? fromPackage}) {
    final types = project.staticTypes;
    return types.name(types.field(this), fromPackage: fromPackage);
  }

  /// Written or inherited method return type, including implicit dynamic.
  String? resolvedReturnTypeName(HeimdallProject project, {String? fromPackage}) {
    final types = project.staticTypes;
    return types.name(types.returnType(node, owner: owner), fromPackage: fromPackage);
  }
}
