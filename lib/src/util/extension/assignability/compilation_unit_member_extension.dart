import 'package:heimdall_test/src/core.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';

/// Assignability queries for [CompilationUnitMember] nodes.
extension CompilationUnitMemberAssignabilityExtension on CompilationUnitMember {
  /// Checks a runtime declaration against a scoped type or a resolved ancestor.
  bool declarationIsAssignableTo(
    String expected,
    HeimdallProject project, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) => TypeAssignability.isDeclarationAssignableTo(this, expected, project, resolution: resolution, fromPackage: fromPackage);

  /// Checks instantiated types while carrying substitutions over hierarchy edges.
  bool instantiatedTypeIsAssignableTo(
    String actual,
    String expected,
    HeimdallProject project, {
    CompilationUnitMember? actualSource,
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) =>
      TypeAssignability.isAssignableTo(this, actual, expected, project, actualSource: actualSource, resolution: resolution, fromPackage: fromPackage);

  /// Follows a declared relationship while preserving type arguments and scopes.
  bool instantiatedTypeHasRelationship(
    String expected,
    HeimdallProject project, {
    required String relationship,
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) => TypeAssignability.hasRelationship(this, expected, project, relationship: relationship, resolution: resolution, fromPackage: fromPackage);
}
