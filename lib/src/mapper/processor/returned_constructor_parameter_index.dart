import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';

/// Names forwarded from matching parameters to named arguments of a returned
/// constructor of the owning class.
@internal
final class ReturnedConstructorParameterIndex {
  /// Reads constructor calls from the member's collected return paths.
  ///
  /// Nested functions and throws are excluded by the member processor.
  /// [owner] supplies the enclosing type and its constructors,
  /// distinguishing named constructors from static calls. [parameterNames] lists
  /// that member's parameters: only same-named parameters forwarded to named
  /// arguments count as updates.
  /// Unknown return expressions contribute no updates; the result is immutable.
  const ReturnedConstructorParameterIndex(this._returns, {required HeimdallDeclaration owner, required Set<String> parameterNames})
    : _owner = owner,
      _parameterNames = parameterNames;

  final Iterable<Expression?> _returns;
  final HeimdallDeclaration _owner;
  final Set<String> _parameterNames;

  /// Field names forwarded in every return. Unsupported return expressions
  /// contribute an empty set so they cannot produce a false pass. Stops once
  /// no fields can be guaranteed across all return paths.
  Set<String> get fieldsUpdatedInEveryReturn {
    if (_parameterNames.isEmpty) {
      return const {};
    }

    final names = _owner.writtenConstructorNames;
    final matcher = _ReturnedConstructorMatcher(_owner.name, names.isEmpty ? const {'new'} : names, _parameterNames);
    Set<String>? fieldsInEveryReturn;

    for (final expression in _returns) {
      final forwardedFields = matcher.forwardedFields(expression);

      if (fieldsInEveryReturn == null) {
        fieldsInEveryReturn = forwardedFields;
      } else {
        fieldsInEveryReturn.retainAll(forwardedFields);
      }

      if (fieldsInEveryReturn.isEmpty) {
        return const {};
      }
    }

    return Set.unmodifiable(fieldsInEveryReturn ?? <String>{});
  }
}

final class _ReturnedConstructorMatcher {
  _ReturnedConstructorMatcher(this.ownerName, this.constructorNames, this.parameterNames);

  final String ownerName;
  final Set<String> constructorNames;
  final Set<String> parameterNames;

  Set<String> forwardedFields(Expression? expression) {
    final arguments = _constructorArguments(expression);

    if (arguments == null) {
      return {};
    }

    final fields = <String>{};

    for (final argument in arguments.arguments.whereType<NamedArgument>()) {
      final name = argument.name.lexeme;

      if (!parameterNames.contains(name)) {
        continue;
      }

      if (_ReturnedConstructorSyntax.forwardsParameter(argument.argumentExpression, name)) {
        fields.add(name);
      }
    }

    return fields;
  }

  ArgumentList? _constructorArguments(Expression? expression) {
    if (expression is InstanceCreationExpression) {
      return _isOwnerConstructor(expression.constructorName) ? expression.argumentList : null;
    }

    if (expression is! MethodInvocation) {
      return null;
    }

    final target = expression.target;
    final methodName = expression.methodName;

    if (target == null) {
      final isUnnamedConstructor = methodName.name == ownerName && constructorNames.contains('new');

      if (isUnnamedConstructor && !methodName.isShadowedValueName(ownerName)) {
        return expression.argumentList;
      }

      return null;
    }

    if (target is! SimpleIdentifier || target.name != ownerName || target.isShadowedValueName(ownerName)) {
      return null;
    }

    return constructorNames.contains(methodName.name) ? expression.argumentList : null;
  }

  bool _isOwnerConstructor(ConstructorName constructor) {
    final type = constructor.type;

    if (type.importPrefix == null && type.name.lexeme == ownerName) {
      return constructorNames.contains(constructor.name?.name ?? 'new');
    }

    // Without resolution, `Owner.named()` can be parsed as a prefixed type.
    final hasOwnerAsPrefix = type.importPrefix?.name.lexeme == ownerName;
    return hasOwnerAsPrefix && constructor.name == null && constructorNames.contains(type.name.lexeme);
  }
}

/// Recognizes parameter forwarding and rejects names shadowed by local bindings.
abstract final class _ReturnedConstructorSyntax {
  static bool forwardsParameter(Expression expression, String name) {
    if (expression is ParenthesizedExpression) {
      return forwardsParameter(expression.expression, name);
    }

    if (expression is SimpleIdentifier) {
      return expression.name == name && !_hasLocalShadow(expression);
    }

    if (expression is BinaryExpression && expression.operator.lexeme == '??') {
      return forwardsParameter(expression.leftOperand, name) && _isCurrentField(expression.rightOperand, name);
    }

    return false;
  }

  static bool _isCurrentField(Expression expression, String name) {
    if (expression is ParenthesizedExpression) {
      return _isCurrentField(expression.expression, name);
    }

    return expression is PropertyAccess && expression.target is ThisExpression && expression.propertyName.name == name;
  }

  static bool _hasLocalShadow(SimpleIdentifier identifier) {
    for (var parent = identifier.parent; parent != null; parent = parent.parent) {
      if (parent is MethodDeclaration) {
        return false;
      }

      if (parent is Block) {
        for (final statement in parent.statements) {
          if (statement.offset >= identifier.offset) {
            break;
          }

          if (statement is VariableDeclarationStatement && statement.variables.variables.any((variable) => variable.name.lexeme == identifier.name)) {
            return true;
          }

          if (statement is FunctionDeclarationStatement && statement.functionDeclaration.name.lexeme == identifier.name) {
            return true;
          }

          if (statement is PatternVariableDeclarationStatement && statement.declaration.pattern.declaresName(identifier.name)) {
            return true;
          }
        }
      }

      if (parent is ForStatement && parent.forLoopParts.declaresName(identifier.name)) {
        return true;
      }

      if (parent is CatchClause &&
          (parent.exceptionParameter?.name.lexeme == identifier.name || parent.stackTraceParameter?.name.lexeme == identifier.name)) {
        return true;
      }

      if (parent is IfStatement &&
          parent.caseClause != null &&
          parent.thenStatement.offset <= identifier.offset &&
          identifier.end <= parent.thenStatement.end &&
          (parent.caseClause!).declaresName(identifier.name)) {
        return true;
      }

      if (parent is SwitchPatternCase && parent.guardedPattern.pattern.declaresName(identifier.name)) {
        return true;
      }

      if (parent is SwitchExpressionCase && parent.guardedPattern.pattern.declaresName(identifier.name)) {
        return true;
      }
    }

    return false;
  }
}
