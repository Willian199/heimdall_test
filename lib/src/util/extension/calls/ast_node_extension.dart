import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/analysis/type_name_query.dart';
import 'package:heimdall_test/src/util/analysis/type_relations.dart';
import 'package:heimdall_test/src/util/extension/expression_extension.dart';
import 'package:heimdall_test/src/util/extension/lookup/compilation_unit_member_extension.dart';
import 'package:heimdall_test/src/util/type_use.dart';

/// Call queries for [AstNode] nodes.
extension AstNodeCallsExtension on AstNode {
  /// Matches this invocation without traversing its descendants again.
  String? matchingStaticMethod(
    String targetType,
    Set<String> requested,
    HeimdallProject project,
    HeimdallDeclaration owner, {
    Set<String>? found,
    TypeResolution? resolution,
    String? fromPackage,
  }) {
    final node = this;
    final String name;
    final String? reference;
    switch (node) {
      case MethodInvocation():
        name = node.methodName.name;
        if (!requested.contains(name) || (found?.contains(name) ?? false)) {
          return null;
        }
        reference = node.target.qualifiedName;
      case FunctionExpressionInvocation():
        final function = node.function.qualifiedName;
        final dot = function?.lastIndexOf('.') ?? -1;
        if (function == null || dot < 1) {
          return null;
        }
        name = function.substring(dot + 1);
        if (!requested.contains(name) || (found?.contains(name) ?? false)) {
          return null;
        }
        reference = function.substring(0, dot);
      default:
        return null;
    }
    if (reference == null) {
      return null;
    }
    final written = reference == targetType || reference.endsWith('.$targetType');
    if (resolution == TypeResolution.textual) {
      return written ? name : null;
    }
    if (resolution == null && !written || node.hasValueReceiver(reference, project, owner: owner)) {
      return null;
    }

    final HeimdallDeclaration? type;
    if (resolution != null) {
      final receiver = TypeUse(name: reference, source: owner.node);
      final resolved = TypeRelations.resolveRelationshipType(receiver, project);
      type = resolved?.reference?.model;
      final query = TypeNameQuery(project, resolution, fromPackage, includeTypeArguments: false);
      if (type == null || !query.names(receiver, resolved: resolved).contains(targetType)) {
        return null;
      }
    } else {
      final result = owner.node.resolveCallType(project, reference);
      type = result.model;
      if (result.ambiguous || fromPackage != null && type?.unit.package.name != fromPackage) {
        return null;
      }
      if (type == null) {
        return reference == targetType ? name : null;
      }
    }

    if (!type.methods.any((method) => method.name.lexeme == name && method.isStatic && !method.isGetter && !method.isSetter)) {
      return null;
    }
    return type.writtenConstructorNames.contains(name) ? null : name;
  }

  /// Returns the source offset of the static method name in this node.
  int get staticMethodInvocationNameOffset {
    return switch (this) {
      MethodInvocation(:final methodName) => methodName.offset,
      FunctionExpressionInvocation(:final function) => switch (function) {
        PrefixedIdentifier(:final identifier) => identifier.offset,
        PropertyAccess(:final propertyName) => propertyName.offset,
        _ => function.offset,
      },
      _ => offset,
    };
  }
}
