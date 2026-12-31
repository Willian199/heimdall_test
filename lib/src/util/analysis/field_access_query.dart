import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/lookup/compilation_unit_member_extension.dart';
import 'package:heimdall_test/src/util/extension/named_type_extension.dart';
import 'package:heimdall_test/src/util/extension/simple_identifier_extension.dart';
import 'package:meta/meta.dart';

/// Matches written references before following inherited field declarations.
@internal
abstract final class FieldAccessQuery {
  /// Visits executable syntax once. Local matches are available immediately.
  static Set<String> matches(
    HeimdallMember member,
    HeimdallProject project,
    Set<String> requested, {
    required bool firstMatchOnly,
  }) {
    final owner = member.owner;
    final found = <String>{};
    final inherited = <String>{};
    for (final identifier in member.executableExpressions.whereType<SimpleIdentifier>()) {
      final name = identifier.name;
      if (!requested.contains(name) || found.contains(name) || inherited.contains(name) || !_usesOwnProperty(identifier)) {
        continue;
      }
      if (owner.declaredPropertyNames.contains(name)) {
        found.add(name);
        if (firstMatchOnly) {
          return found;
        }
      } else {
        inherited.add(name);
      }
      if (found.length + inherited.length == requested.length) {
        break;
      }
    }

    if (inherited.isEmpty) {
      return found;
    }

    // Only referenced, non-local names need a hierarchy traversal.
    final visited = {owner};
    void visit(HeimdallDeclaration declaration) {
      for (final parent in declaration.declaredParentTypes) {
        if (parent.parent is ImplementsClause) {
          continue;
        }
        final model = declaration.node.declarationModelNamed(project, parent.referenceName);
        if (model == null || !visited.add(model)) {
          continue;
        }
        for (final name in inherited.intersection(model.declaredPropertyNames)) {
          inherited.remove(name);
          found.add(name);
          if (firstMatchOnly) {
            return;
          }
        }
        if (inherited.isEmpty) {
          return;
        }
        visit(model);
        if (inherited.isEmpty || firstMatchOnly && found.isNotEmpty) {
          return;
        }
      }
    }

    visit(owner);
    return found;
  }

  static bool _usesOwnProperty(SimpleIdentifier identifier) {
    final parent = identifier.parent;
    // Dart parses callback() as a method invocation even when callback is a
    // field. The property lookup above distinguishes it from an ordinary method.
    if (parent is MethodInvocation && identical(parent.methodName, identifier)) {
      final target = parent.realTarget;
      return target == null ? !identifier.isShadowedValue : _isOwnReceiver(target);
    }
    if (!identifier.isValueReference) {
      return false;
    }
    if (parent is PrefixedIdentifier && identical(parent.identifier, identifier)) {
      return false;
    }
    if (parent is PropertyAccess && identical(parent.propertyName, identifier)) {
      return _isOwnReceiver(parent.realTarget);
    }
    return !identifier.isShadowedValue;
  }

  static bool _isOwnReceiver(Expression target) => switch (target.unParenthesized) {
    ThisExpression() || SuperExpression() => true,
    _ => false,
  };
}
