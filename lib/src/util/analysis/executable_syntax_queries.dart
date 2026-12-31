import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/analysis/expression_filter.dart';
import 'package:heimdall_test/src/util/extension/calls/heimdall_declaration_extension.dart';
import 'package:heimdall_test/src/util/extension/expression_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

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
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
    String? receiver,
    String constructorName = '',
    Map<String, String> namedArguments = const {},
    List<String>? positionalArguments,
    bool exactArguments = false,
  }) {
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'Must not be empty');
    }

    final named = namedArguments.map((name, source) => MapEntry(name, ExpressionFilter(source)));
    final positional = positionalArguments?.map(ExpressionFilter.new).toList();

    bool matchesArguments(ArgumentList arguments) {
      if (named.isEmpty && positional == null) {
        return !exactArguments || arguments.arguments.isEmpty;
      }

      Map<String, Expression>? actualNamed;
      var positionalCount = 0;

      for (final argument in arguments.arguments) {
        if (argument is NamedArgument) {
          (actualNamed ??= {})[argument.name.lexeme] = argument.argumentExpression;
        } else {
          if (positional != null && (positionalCount >= positional.length || !positional[positionalCount].matches(argument.argumentExpression))) {
            return false;
          }
          positionalCount++;
        }
      }

      if (positional != null && positionalCount != positional.length) {
        return false;
      }

      for (final entry in named.entries) {
        final actual = actualNamed?[entry.key];

        if (actual == null || !entry.value.matches(actual)) {
          return false;
        }
      }

      return !exactArguments || ((actualNamed?.length ?? 0) == named.length && positionalCount == (positional?.length ?? 0));
    }

    return (expression, project) {
      if (constructor) {
        final arguments = switch (expression) {
          InstanceCreationExpression(:final argumentList) || MethodInvocation(:final argumentList) => argumentList,
          _ => null,
        };
        if (arguments == null || !matchesArguments(arguments)) {
          return false;
        }
        final source = expression.thisOrAncestorMatching((node) => node is CompilationUnitMember && node.parent is CompilationUnit);
        return source is CompilationUnitMember &&
            project
                .declarationOf(source)
                .matchesConstructorCall(
                  expression,
                  project,
                  (value) => value.matchesTypeName(name),
                  resolution: resolution,
                  fromPackage: fromPackage,
                  constructorName: constructorName,
                );
      }

      if (expression is! MethodInvocation || expression.methodName.name != name) {
        return false;
      }

      if (receiver != null && (expression.realTarget?.toSource() ?? '') != receiver) {
        return false;
      }

      final owner = expression.thisOrAncestorMatching((node) => node is CompilationUnitMember && node.parent is CompilationUnit);
      if (owner is CompilationUnitMember && project.declarationOf(owner).invokedConstructorType(expression, project) != null) {
        return false;
      }

      return matchesArguments(expression.argumentList);
    };
  }
}
