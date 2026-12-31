import 'package:analyzer/dart/ast/ast.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/analysis/type_name_query.dart';
import 'package:heimdall_test/src/util/analysis/type_relations.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';
import 'package:heimdall_test/src/util/extension/type_argument_list_extension.dart';
import 'package:heimdall_test/src/util/type_use.dart';

/// Type-name queries for annotation syntax, retaining written generic arguments.
extension AnnotationExtension on Annotation {
  /// Matches the annotation name and any generic arguments supplied in [expected].
  bool hasTypeName(
    String expected, {
    required HeimdallProject project,
    required CompilationUnitMember source,
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    if (resolution != TypeResolution.direct) {
      return typeNames(project, source, resolution: resolution, fromPackage: fromPackage).any((name) => name.matchesTypeName(expected));
    }
    final arguments = typeArguments.signatureTypeArguments;
    if (arguments == null) {
      return false;
    }
    final actual = project.staticTypes.resolvedAnnotation(this, source, resolution: resolution);
    if (actual == null || actual.reference == null || fromPackage != null && actual.reference?.model?.unit.package.name != fromPackage) {
      return false;
    }
    if ('${name.name}$arguments'.matchesTypeName(expected) || '${name.name.split('.').last}$arguments'.matchesTypeName(expected)) {
      return true;
    }
    // A constant's type may use a prefix that means something else at the
    // annotation site. Compare declarations in their own scopes.
    final target = TypeRelations.resolveRelationshipType(
      TypeUse.query(text: expected, source: source),
      project,
      resolution: resolution,
    );
    if (target == null) {
      return false;
    }
    final resolved = target.reference == null && !target.type.name.contains('.')
        ? TypeRelations.inheritedTarget(actual.reference, target.type)
        : target;
    return resolved != null &&
        TypeRelations.exactResolvedRelationshipType(actual, resolved, project, wildcardOuterArguments: true, resolution: resolution);
  }

  /// Written spelling and resolved type spellings, retaining generic arguments.
  /// Constant names remain queryable alongside their declared or inferred type.
  Iterable<String> typeNames(
    HeimdallProject project,
    CompilationUnitMember source, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) sync* {
    final arguments = typeArguments.signatureTypeArguments;

    if (arguments == null) {
      return;
    }

    if (resolution == TypeResolution.textual) {
      yield '${name.name}$arguments';
      if (name.name.contains('.')) {
        yield '${name.name.split('.').last}$arguments';
      }
      return;
    }
    final root = project.staticTypes.resolvedAnnotation(this, source, resolution: resolution);
    if (root == null) {
      return;
    }
    yield* TypeNameQuery(project, resolution, fromPackage).names(root.type, resolved: root);
    final reference = root.reference;
    if (reference != null && (fromPackage == null || reference.model?.unit.package.name == fromPackage)) {
      if (root.type.arguments.isNotEmpty) {
        yield root.type.name;
        yield reference.declaration.name;
      }
      yield '${name.name}$arguments';
      yield '${name.name.split('.').last}$arguments';
    }
  }
}
