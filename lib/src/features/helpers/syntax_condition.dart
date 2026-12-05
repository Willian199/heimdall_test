import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/analysis/executable_syntax_queries.dart';
import 'package:heimdall_test/src/util/extension/expression_extension.dart';

/// Reports matching expressions or the subject when required syntax is missing.
HeimdallCondition<T> syntaxCondition<T>(String description, SyntaxMatch match, {bool prohibited = false}) {
  return HeimdallCondition(description, (subject, project) {
    final matches = scopedExpressions(subject as Object).where((expression) => match(expression, project)).toList();
    final passed = prohibited ? matches.isEmpty : matches.isNotEmpty;
    return HeimdallFindings(
      subject: subject,
      passed: passed,
      findings: [
        for (final expression in matches) _expressionFinding(subject, expression, description),
        if (!prohibited && matches.isEmpty) HeimdallValidationInfo.forSubject(subject, 'Should $description'),
      ],
    );
  });
}

HeimdallValidationInfo _expressionFinding(Object subject, Expression expression, String message) {
  final offset = expression.isNullAssertion ? (expression as PostfixExpression).operator.offset : expression.offset;
  if (subject is HeimdallMember) {
    final location = subject.sourceLocationAt(offset);
    return HeimdallValidationInfo(filePath: subject.sourcePath, line: location.line, column: location.column, message: message);
  }
  final file = subject as HeimdallSourceFile;
  final location = file.sourceLocationAt(offset);
  return HeimdallValidationInfo(filePath: file.absolutePath, line: location.lineNumber, column: location.columnNumber, message: message);
}
