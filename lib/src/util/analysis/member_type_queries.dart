import 'package:heimdall_test/heimdall_test.dart';

/// Textual projections of the snapshot's shared static type resolution.
extension MemberTypeQueries on HeimdallMember {
  /// Written or inferred field type, or null for unknown/non-field members.
  String? resolvedFieldTypeName(HeimdallProject project) => project.staticTypes.name(project.staticTypes.field(this));

  /// Written or inherited method return type, including implicit dynamic.
  String? resolvedReturnTypeName(HeimdallProject project) => project.staticTypes.name(project.staticTypes.returnType(node));
}
