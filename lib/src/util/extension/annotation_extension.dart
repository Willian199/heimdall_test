import 'package:analyzer/dart/ast/ast.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/analysis/type_name_query.dart';
import 'package:heimdall_test/src/util/analysis/type_relations.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';
import 'package:heimdall_test/src/util/extension/type_argument_list_extension.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';

/// Type-name queries for annotation syntax, retaining written generic arguments.
extension AnnotationExtension on Annotation {
  /// Matches the annotation name and any generic arguments supplied in [expected].
  bool hasTypeName(
    String expected, {
    required HeimdallProject project,
    required CompilationUnitMember source,
    TypeResolution? resolution,
    String? fromPackage,
  }) {
    if (resolution != null) {
      return typeNames(
        project,
        source,
        resolution: resolution,
        fromPackage: fromPackage,
      ).any((name) => name.matchesTypeName(expected));
    }
    final arguments = typeArguments.signatureTypeArguments;

    if (arguments == null) {
      return false;
    }
    late final actual = project.staticTypes.annotation(this, source);
    if (fromPackage != null && !TypeAssignability.isFromPackage(actual, project, fromPackage)) {
      return false;
    }
    // Written names belong to the consumer's scope. Resolved constant types
    // can originate elsewhere, where the same prefix denotes another library.
    if ('${name.name}$arguments'.matchesTypeName(expected)) {
      return true;
    }

    final expectedHead = expected.split('<').first;

    if (!expectedHead.contains('.') && '${name.name.split('.').last}$arguments'.matchesTypeName(expected)) {
      return true;
    }

    if (actual == null) {
      return false;
    }

    final resolved = TypeRelations.resolveRelationshipType(actual, project);
    final target = TypeRelations.resolveRelationshipType(TypeUse.query(text: expected, source: source), project);
    if (resolved == null || target == null) {
      return false;
    }
    // Only the outer unqualified name may come from the annotation's own
    // library. Generic arguments retain the query's original scope.
    final expectedType = target.reference == null && !target.type.name.contains('.')
        ? TypeRelations.inheritedTarget(resolved.reference, target.type)
        : target;
    return expectedType != null && TypeRelations.exactResolvedRelationshipType(resolved, expectedType, project, wildcardOuterArguments: true);
  }

  /// Written spelling and resolved type spellings, retaining generic arguments.
  /// Constant names remain queryable alongside their declared or inferred type.
  Iterable<String> typeNames(HeimdallProject project, CompilationUnitMember source, {TypeResolution? resolution, String? fromPackage}) sync* {
    final arguments = typeArguments.signatureTypeArguments;

    if (arguments == null) {
      return;
    }

    late final resolved = project.staticTypes.annotation(this, source);
    if (resolution != null && resolution != TypeResolution.textual) {
      if (resolved != null) {
        yield* TypeNameQuery(project, resolution, fromPackage).names(resolved);
        if (fromPackage == null
            ? TypeAssignability.referenceFor(resolved, project) != null
            : TypeAssignability.isFromPackage(resolved, project, fromPackage)) {
          yield '${name.name}$arguments';
          yield '${name.name.split('.').last}$arguments';
        }
      }
      return;
    }
    if (fromPackage != null && !TypeAssignability.isFromPackage(resolved, project, fromPackage)) {
      return;
    }
    final actual = '${name.name}$arguments';
    yield actual;

    if (name.name.contains('.')) {
      yield '${name.name.split('.').last}$arguments';
    }

    if (resolution == TypeResolution.textual) {
      return;
    }
    if (resolved != null) {
      yield resolved.text;
      yield resolved.name;
      yield resolved.name.split('.').last;
      yield '${resolved.name.split('.').last}${resolved.arguments.isEmpty ? '' : '<${resolved.arguments.map((type) => type.text).join(', ')}>'}${resolved.nullable ? '?' : ''}';
    }
  }
}
