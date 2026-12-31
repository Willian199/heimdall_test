import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/analysis/function_type_syntax.dart';
import 'package:heimdall_test/src/util/analysis/static_type_evaluation.dart';
import 'package:heimdall_test/src/util/analysis/type_relations.dart';
import 'package:heimdall_test/src/util/extension/type_use_extension.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

/// Creates an independent evaluation for each static type query.
final class StaticTypeResolver {
  /// Creates queries over the supplied immutable source inputs.
  StaticTypeResolver(this.project);

  /// Immutable inputs; execution collections are created per query.
  final HeimdallProject project;

  /// Computes field with execution state confined to this operation.
  TypeUse? field(HeimdallMember member) => StaticTypeEvaluation(project, subject: member.owner).field(member);

  /// Computes fieldIsNullable with execution state confined to this operation.
  bool? fieldIsNullable(HeimdallMember member) => StaticTypeEvaluation(project, subject: member.owner).fieldIsNullable(member);

  /// Computes annotation with execution state confined to this operation.
  TypeUse? annotation(Annotation annotation, CompilationUnitMember source) =>
      StaticTypeEvaluation(project).annotation(annotation, source)?.expandedIn(project);

  /// Keeps the defining declaration for package and hierarchy checks.
  @internal
  ResolvedTypeUse? resolvedAnnotation(Annotation annotation, CompilationUnitMember source, {required TypeResolution resolution}) {
    final type = StaticTypeEvaluation(project).annotation(annotation, source);
    return type == null ? null : TypeRelations.resolveRelationshipType(type, project, resolution: resolution);
  }

  /// Formats a type name for the textual DSL without allocating an evaluation.
  String? name(TypeUse? type, {String? fromPackage}) {
    if (type == null || fromPackage != null && !TypeAssignability.isFromPackage(type, project, fromPackage)) {
      return null;
    }

    if (type.function != null) {
      return FunctionTypeSyntax.name(nullable: type.nullable);
    }

    return type.text;
  }

  /// Computes returnType with execution state confined to this operation.
  TypeUse? returnType(ClassMember member, {HeimdallDeclaration? owner}) => StaticTypeEvaluation(project).returnType(member, owner: owner);

  /// Computes variable with execution state confined to this operation.
  TypeUse? variable(VariableDeclaration variable, CompilationUnitMember source, {ReferenceLibrary? library}) =>
      StaticTypeEvaluation(project).variable(variable, source, library: library);

  /// Computes parameter with execution state confined to this operation.
  TypeUse? parameter(
    FormalParameter parameter,
    CompilationUnitMember source, {
    ClassMember? member,
    ReferenceLibrary? library,
    HeimdallDeclaration? owner,
  }) => StaticTypeEvaluation(project).parameter(parameter, source, member: member, library: library, owner: owner);

  /// Computes methodReturn with execution state confined to this operation.
  TypeUse? methodReturn(MethodDeclaration method, CompilationUnitMember source, {ReferenceLibrary? library}) =>
      StaticTypeEvaluation(project).methodReturn(method, source, library: library);

  /// Computes expression with execution state confined to this operation.
  TypeUse? expression(Expression value, CompilationUnitMember source, {ReferenceLibrary? library}) =>
      StaticTypeEvaluation(project).expression(value, source, library: library);
}
