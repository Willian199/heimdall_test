import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/analysis/expression_filter.dart';
import 'package:heimdall_test/src/util/extension/calls/heimdall_declaration_extension.dart';
import 'package:heimdall_test/src/util/extension/expression_extension.dart';
import 'package:heimdall_test/src/util/extension/lookup/compilation_unit_member_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';
import 'package:heimdall_test/src/util/extension/type_argument_list_extension.dart';

/// Internal syntax matcher shared by file and member DSL features.
typedef SyntaxMatch = bool Function(Expression expression, HeimdallProject project);

/// Stateless source operations; no computed result is retained.
abstract final class ExecutableSyntaxProcessor {
  /// Returns cached expressions for a file or member.
  static Iterable<Expression> scopedExpressions(Object subject) {
    return switch (subject) {
      HeimdallMember() => subject.executableExpressions,
      HeimdallSourceFile() => subject.expressions,
      _ => const <Expression>[],
    };
  }

  /// Matches a null assertion in a project-aware syntax query.
  static bool nullAssertionMatch(Expression expression, HeimdallProject _) => expression.isNullAssertion;

  /// Returns whether any expression in [subject] matches [match].
  static bool hasSyntaxMatch(Object subject, HeimdallProject project, SyntaxMatch match) =>
      ExecutableSyntaxProcessor.scopedExpressions(subject).any((expression) => match(expression, project));

  /// Matches expression tokens, preserving literal contents and token boundaries.
  static SyntaxMatch expressionMatcher(String source) {
    final expected = ExpressionFilter(source);

    return (expression, _) => expected.matches(expression);
  }

  /// Matches a syntactically named call and its argument expressions.
  static SyntaxMatch invocationMatcher(
    String name, {
    required bool constructor,
    String? receiver,
    String constructorName = '',
    Map<String, String> namedArguments = const {},
    List<String>? positionalArguments,
    bool exactArguments = false,
    bool strictNullability = false,
  }) {
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'Must not be empty');
    }

    final named = namedArguments.map((name, source) => MapEntry(name, ExpressionFilter(source)));
    final positional = positionalArguments?.map(ExpressionFilter.new).toList();
    final genericStart = name.indexOf('<');
    final constructorTypeName = (genericStart < 0 ? name : name.substring(0, genericStart)).trim();

    return (expression, project) {
      ArgumentList? arguments;

      if (constructor) {
        if (expression is InstanceCreationExpression) {
          final call = expression.constructorName;
          final type = call.type;
          final prefix = type.importPrefix?.name.lexeme;
          final typeArguments = type.typeArguments.signatureTypeArguments;

          if (typeArguments == null) {
            return false;
          }

          final unqualified = '${type.name.lexeme}$typeArguments';
          final typeName = prefix == null ? unqualified : '$prefix.$unqualified';
          final actualName = call.name?.name ?? '';
          final matches =
              (typeName.matchesTypeName(name, strictNullability: strictNullability) ||
                  unqualified.matchesTypeName(name, strictNullability: strictNullability)) &&
              actualName == constructorName;
          // The parser can represent `new Type.named()` as a prefixed type.
          final splitNamed =
              actualName.isEmpty &&
              prefix == constructorTypeName &&
              type.name.lexeme == constructorName &&
              '$prefix$typeArguments'.matchesTypeName(name, strictNullability: strictNullability);

          if (!matches && !splitNamed) {
            return false;
          }

          arguments = expression.argumentList;
        } else if (expression is MethodInvocation) {
          if (!ExecutableSyntaxProcessor._matchesConstructorReference(
            expression,
            constructorTypeName,
            constructorName,
            project,
            expectedType: name,
            strictNullability: strictNullability,
          )) {
            return false;
          }

          arguments = expression.argumentList;
        }
      } else if (expression is MethodInvocation && expression.methodName.name == name) {
        if (receiver != null && (expression.realTarget?.toSource() ?? '') != receiver) {
          return false;
        }

        final owner = expression.thisOrAncestorMatching((node) => node is CompilationUnitMember && node.parent is CompilationUnit);
        if (owner is CompilationUnitMember && project.declarationOf(owner).invokedConstructorType(expression, project) != null) {
          return false;
        }

        arguments = expression.argumentList;
      }

      if (arguments == null) {
        return false;
      }

      if (named.isEmpty && positional == null) {
        return !exactArguments || arguments.arguments.isEmpty;
      }

      final actualNamed = <String, Expression>{};
      final actualPositional = <Expression>[];

      for (final argument in arguments.arguments) {
        if (argument is NamedArgument) {
          actualNamed[argument.name.lexeme] = argument.argumentExpression;
        } else {
          actualPositional.add(argument.argumentExpression);
        }
      }

      for (final entry in named.entries) {
        final actual = actualNamed[entry.key];

        if (actual == null || !entry.value.matches(actual)) {
          return false;
        }
      }

      if (positional != null) {
        if (actualPositional.length != positional.length) {
          return false;
        }

        for (var index = 0; index < positional.length; index++) {
          if (!positional[index].matches(actualPositional[index])) {
            return false;
          }
        }
      }

      return !exactArguments || (actualNamed.length == named.length && actualPositional.length == (positional?.length ?? 0));
    };
  }

  static bool _matchesConstructorReference(
    MethodInvocation invocation,
    String typeName,
    String constructorName,
    HeimdallProject project, {
    required String expectedType,
    required bool strictNullability,
  }) {
    if (invocation.isCascaded) {
      return false;
    }

    final target = invocation.target?.toSource();
    final reference = target == null ? invocation.methodName.name : '$target.${invocation.methodName.name}';
    final expected = constructorName.isEmpty ? typeName : '$typeName.$constructorName';
    String effectiveType;

    if (reference == expected) {
      if (typeName.contains('.')) {
        if (!ExecutableSyntaxProcessor._hasImportPrefix(invocation, typeName.substring(0, typeName.lastIndexOf('.')))) {
          return false;
        }
      }

      effectiveType = typeName;
    } else {
      if (!reference.endsWith('.$expected')) {
        return false;
      }

      final prefix = reference.substring(0, reference.length - expected.length - 1);

      if (!ExecutableSyntaxProcessor._hasImportPrefix(invocation, prefix)) {
        return false;
      }

      effectiveType = '$prefix.$typeName';
    }

    final typeArguments = invocation.typeArguments.signatureTypeArguments;

    if (typeArguments == null) {
      return false;
    }

    if (!'$effectiveType$typeArguments'.matchesTypeName(expectedType, strictNullability: strictNullability) &&
        !'$typeName$typeArguments'.matchesTypeName(expectedType, strictNullability: strictNullability)) {
      return false;
    }

    if (invocation.hasValueReceiver(effectiveType, project)) {
      return false;
    }

    final node = invocation.thisOrAncestorMatching((ancestor) => ancestor is CompilationUnitMember && ancestor.parent is CompilationUnit);

    if (node is! CompilationUnitMember) {
      return true;
    }

    final result = node.resolveCallType(project, effectiveType);
    if (result.ambiguous) {
      return false;
    }
    final declaration = result.model;

    if (declaration == null) {
      return true;
    }

    final names = declaration.writtenConstructorNames;
    if (constructorName.isEmpty && declaration.node is ClassDeclaration && names.isEmpty) {
      return true;
    }
    return names.contains(constructorName.isEmpty ? 'new' : constructorName);
  }

  static bool _hasImportPrefix(MethodInvocation invocation, String prefix) {
    for (var node = invocation.parent; node != null; node = node.parent) {
      if (node is CompilationUnit) {
        return node.directives.whereType<ImportDirective>().any((directive) => directive.prefix?.name == prefix);
      }
    }

    return false;
  }
}
