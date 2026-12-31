import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/analysis/type_name_query.dart';
import 'package:heimdall_test/src/util/extension/expression_extension.dart';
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
    TypeResolution resolution = TypeResolution.direct,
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
        if (node.realTarget == null) {
          final binding = StaticValueLookup(project, subject: owner).lookup(name, node, owner.node)?.node;
          if (binding is! MethodDeclaration || !binding.isStatic || binding.isGetter || !owner.methods.contains(binding)) {
            return null;
          }
          reference = owner.name;
        } else {
          reference = node.target.qualifiedName;
        }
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
    if (resolution == TypeResolution.textual) {
      return reference == targetType || reference.endsWith('.$targetType') ? name : null;
    }
    final query = TypeNameQuery(project, resolution, fromPackage, includeTypeArguments: false);
    if (!(node is MethodInvocation && node.realTarget == null) && node.hasValueReceiver(reference, project, owner: owner)) {
      return null;
    }

    bool declaresMethod(HeimdallDeclaration type) =>
        type.methods.any((method) => method.name.lexeme == name && method.isStatic && !method.isGetter && !method.isSetter) &&
        !type.writtenConstructorNames.contains(name);

    final receiver = TypeUse(name: reference, source: owner.node);
    final resolved = query.resolve(receiver, (value) => value == targetType);
    final type = query.callOwner(resolved)?.reference?.model;
    if (type == null || !declaresMethod(type)) {
      return null;
    }
    return query.names(receiver, resolved: resolved).contains(targetType) ? name : null;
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
