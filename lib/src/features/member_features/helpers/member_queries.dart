import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_findings.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/heimdall_validation_info.dart';
import 'package:heimdall_test/src/mapper/export.dart';

/// Applies the same member test to negative selections without changing its label format.
HeimdallPredicate<HeimdallMember> negativeMemberPredicate(HeimdallPredicate<HeimdallMember> predicate) =>
    HeimdallPredicate('not ${predicate.description}', (item, project) => !predicate.test(item, project));

/// Keeps the existing positive and prohibited diagnostics for a shared predicate.
HeimdallCondition<HeimdallMember> memberPredicateCondition(HeimdallPredicate<HeimdallMember> predicate, {bool prohibited = false}) =>
    prohibited ? prohibitedMemberCondition(predicate.description, predicate.test) : memberCondition(predicate.description, predicate.test);

/// Creates a member condition from a boolean [test].
HeimdallCondition<HeimdallMember> memberCondition(
  String description,
  bool Function(HeimdallMember item, HeimdallProject project) test,
) {
  return HeimdallCondition(description, (item, project) {
    final passed = test(item, project);
    final location = item.location;
    final findings = [
      HeimdallValidationInfo(
        filePath: item.sourcePath,
        line: item.line,
        column: location.columnNumber,
        message: passed ? '${item.ownerName}.${item.name} matches $description' : '${item.ownerName}.${item.name} should $description',
      ),
    ];
    return HeimdallFindings(
      subject: item,
      passed: passed,
      findings: findings,
    );
  });
}

/// Creates a member condition that fails when a prohibited structure is found.
///
/// [description] names the prohibited structure; the condition adds `not` to
/// describe the requirement while findings retain `must not` diagnostics.
HeimdallCondition<HeimdallMember> prohibitedMemberCondition(
  String description,
  bool Function(HeimdallMember item, HeimdallProject project) test, {
  int Function(HeimdallMember item)? offset,
}) {
  return HeimdallCondition('not $description', (item, project) {
    if (!test(item, project)) {
      return HeimdallFindings(
        subject: item,
        passed: true,
      );
    }

    final sourceOffset = offset?.call(item);

    final location = sourceOffset == null
        ? (
            line: item.location.lineNumber,
            column: item.location.columnNumber,
          )
        : item.sourceLocationAt(sourceOffset);

    final findings = [
      HeimdallValidationInfo(
        filePath: item.sourcePath,
        line: location.line,
        column: location.column,
        message: '${item.ownerName}.${item.name} must not $description',
      ),
    ];

    return HeimdallFindings(
      subject: item,
      passed: false,
      findings: findings,
    );
  });
}
