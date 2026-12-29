import 'package:heimdall_test/src/core.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';

/// Relationship queries starting at a canonical declaration.
extension HeimdallDeclarationRelationshipsExtension on HeimdallDeclaration {
  /// Returns `true` when this node is assignable to a type whose name matches [test].
  bool isAssignableToTypeNamedWhere(HeimdallProject project, bool Function(String typeName) test) =>
      TypeAssignability.hasTypeNameWhere(this, project, test);

  /// Returns `true` when this node extends a type whose name matches [test].
  bool extendsTypeNamedWhere(
    HeimdallProject project,
    bool Function(String typeName) test, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) => TypeAssignability.hasTypeNameWhere(this, project, test, relationship: 'extends', resolution: resolution, fromPackage: fromPackage);

  /// Returns `true` when this node implements a type whose name matches [test].
  bool implementsTypeNamedWhere(
    HeimdallProject project,
    bool Function(String typeName) test, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) => TypeAssignability.hasTypeNameWhere(this, project, test, relationship: 'implements', resolution: resolution, fromPackage: fromPackage);

  /// Returns `true` when this node mixes in a type whose name matches [test].
  bool mixesInTypeNamedWhere(
    HeimdallProject project,
    bool Function(String typeName) test, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) => TypeAssignability.hasTypeNameWhere(this, project, test, relationship: 'mixins', resolution: resolution, fromPackage: fromPackage);
}
