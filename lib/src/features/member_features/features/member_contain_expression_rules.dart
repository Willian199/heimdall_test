import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/syntax_condition.dart';

/// Predicate-side contain expression rules.
extension MemberContainExpressionPredicateRules on MemberPredicateBuilder {
  /// Matches the specified syntax.
  MemberPredicateBuilder containExpression(String expression) => satisfy(_matches(expression));

  /// Rejects the specified syntax.
  MemberPredicateBuilder notContainExpression(String expression) => satisfy(_matches(expression, prohibited: true));

  /// Matches all of [expressions].
  MemberPredicateBuilder containAllExpressions(Iterable<String> expressions) {
    final values = expressions.toNonEmptyList('expressions');
    return satisfy(HeimdallPredicate.allOf(values.map(_matches)));
  }

  /// Matches any of [expressions].
  MemberPredicateBuilder containAnyExpression(Iterable<String> expressions) {
    final values = expressions.toNonEmptyList('expressions');
    return satisfy(HeimdallPredicate.anyOf(values.map(_matches)));
  }

  /// Matches none of [expressions].
  MemberPredicateBuilder containNoExpressions(Iterable<String> expressions) {
    final values = expressions.toNonEmptyList('expressions');
    return satisfy(HeimdallPredicate.noneOf(values.map(_matches)));
  }
}

/// Should-side contain expression rules.
extension MemberContainExpressionShouldRules on MemberShouldBuilder {
  /// Matches the specified syntax.
  HeimdallRule<HeimdallMember> containExpression(String expression) => satisfy(_requires(expression));

  /// Rejects the specified syntax.
  HeimdallRule<HeimdallMember> notContainExpression(String expression) => satisfy(_requires(expression, prohibited: true));

  /// Matches all of [expressions].
  HeimdallRule<HeimdallMember> containAllExpressions(Iterable<String> expressions) {
    final values = expressions.toNonEmptyList('expressions');
    return satisfy(HeimdallCondition.allOf(values.map(_requires)));
  }

  /// Matches any of [expressions].
  HeimdallRule<HeimdallMember> containAnyExpression(Iterable<String> expressions) {
    final values = expressions.toNonEmptyList('expressions');
    return satisfy(HeimdallCondition.anyOf(values.map(_requires)));
  }

  /// Matches none of [expressions].
  HeimdallRule<HeimdallMember> containNoExpressions(Iterable<String> expressions) {
    final values = expressions.toNonEmptyList('expressions');
    return satisfy(HeimdallCondition.noneOf(values.map(_requires)));
  }
}

HeimdallPredicate<HeimdallMember> _matches(
  String expression, {
  bool prohibited = false,
}) {
  final match = ExecutableSyntaxProcessor.expressionMatcher(expression);
  return HeimdallPredicate(
    '${prohibited ? 'not ' : ''}contain expression $expression',
    (item, project) =>
        prohibited ? !ExecutableSyntaxProcessor.hasSyntaxMatch(item, project, match) : ExecutableSyntaxProcessor.hasSyntaxMatch(item, project, match),
  );
}

HeimdallCondition<HeimdallMember> _requires(
  String expression, {
  bool prohibited = false,
}) {
  final match = ExecutableSyntaxProcessor.expressionMatcher(expression);
  return syntaxCondition('${prohibited ? 'not ' : ''}contain expression $expression', match, prohibited: prohibited);
}
