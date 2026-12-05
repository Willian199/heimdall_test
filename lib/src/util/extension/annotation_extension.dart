import 'package:analyzer/dart/ast/ast.dart';
import 'package:heimdall_test/src/mapper/model/heimdall_declaration.dart';
import 'package:heimdall_test/src/mapper/model/heimdall_project.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';
import 'package:heimdall_test/src/util/extension/type_argument_list_extension.dart';
import 'package:heimdall_test/src/util/extension/type_use_extension.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';

/// Type-name queries for annotation syntax, retaining written generic arguments.
extension AnnotationExtension on Annotation {
  /// Matches the annotation name and any generic arguments supplied in [expected].
  bool hasTypeName(String expected, {required bool strictNullability, required HeimdallProject project, required CompilationUnitMember source}) {
    final arguments = typeArguments.signatureTypeArguments;
    if (arguments == null) {
      return false;
    }
    // Written names belong to the consumer's scope. Resolved constant types
    // can originate elsewhere, where the same prefix denotes another library.
    if ('${name.name}$arguments'.matchesTypeName(expected, strictNullability: strictNullability)) {
      return true;
    }
    final expectedHead = expected.split('<').first;
    if (!expectedHead.contains('.') && '${name.name.split('.').last}$arguments'.matchesTypeName(expected, strictNullability: strictNullability)) {
      return true;
    }
    final actual = project.staticTypes.annotation(this, source);
    if (actual == null) {
      return false;
    }
    var target = TypeUse.parse(expected, source).expandedIn(project);
    final actualReference = actual.referenceIn(project);
    final targetReference = target.referenceIn(project);
    if (targetReference != null && actualReference?.declaration != targetReference.declaration) {
      return false;
    }
    if (targetReference == null) {
      if (target.name.contains('.') || target.name != (actualReference?.declaration.name ?? actual.name.split('.').last)) {
        return false;
      }
      // Only the outer unqualified query name is borrowed. Generic arguments
      // keep the consumer scope where the query was written.
      target = TypeUse(actual.name, target.arguments, target.nullable, actual.source, library: actual.library);
    }
    if (target.arguments.isEmpty) {
      return !strictNullability || actual.nullable == target.nullable;
    }
    final left = strictNullability ? actual : _ignoreNullability(actual);
    final right = strictNullability ? target : _ignoreNullability(target);
    return TypeAssignability.isAssignableTypeUse(left, right, project, allowDynamicDowncast: false) &&
        TypeAssignability.isAssignableTypeUse(right, left, project, allowDynamicDowncast: false);
  }

  /// Written spelling and resolved type spellings, retaining generic arguments.
  /// Constant names remain queryable alongside their declared or inferred type.
  Iterable<String> typeNames(HeimdallProject project, CompilationUnitMember source) sync* {
    final arguments = typeArguments.signatureTypeArguments;
    if (arguments == null) {
      return;
    }
    final actual = '${name.name}$arguments';
    yield actual;
    if (name.name.contains('.')) {
      yield '${name.name.split('.').last}$arguments';
    }
    final resolved = project.staticTypes.annotation(this, source);
    if (resolved != null) {
      yield resolved.text;
      yield resolved.name;
      yield resolved.name.split('.').last;
      yield '${resolved.name.split('.').last}${resolved.arguments.isEmpty ? '' : '<${resolved.arguments.map((type) => type.text).join(', ')}>'}${resolved.nullable ? '?' : ''}';
    }
  }
}

TypeUse _ignoreNullability(TypeUse type) {
  final structural = type.annotation is GenericFunctionType || type.annotation is RecordTypeAnnotation;
  final syntax = structural ? TypeUse.parse(type.text.replaceAll('?', ''), type.source, library: type.library) : type;
  return TypeUse(
    syntax.name,
    type.arguments.map(_ignoreNullability).toList(),
    false,
    type.source,
    annotation: syntax.annotation,
    library: type.library,
    parameter: type.parameter,
    bindings: type.bindings.map((name, argument) => MapEntry(name, _ignoreNullability(argument))),
  );
}
