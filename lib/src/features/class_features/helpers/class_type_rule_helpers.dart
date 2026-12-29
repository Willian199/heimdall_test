import 'package:heimdall_test/heimdall_test.dart';

/// Keeps the DSL's negative wording while reusing the positive type query.
HeimdallPredicate<HeimdallDeclaration> negativeTypePredicate(
  String description,
  HeimdallPredicate<HeimdallDeclaration> predicate,
) => HeimdallPredicate(description, (item, project) => !predicate.test(item, project));

/// Evaluates the same type predicate used by the selection and owner rules.
/// [failureRequirement] keeps the full sentence when the DSL uses a shorter
/// label. Regex rules retain a [matchDescription] for inverted diagnostics.
HeimdallCondition<HeimdallDeclaration> classTypeCondition(
  HeimdallPredicate<HeimdallDeclaration> predicate, {
  String? description,
  String? failureRequirement,
  String? matchDescription,
  bool negated = false,
}) {
  final requirement = description ?? predicate.description;
  final label = negated ? 'not $requirement' : requirement;
  final failure = 'should ${negated ? 'not ' : ''}${failureRequirement ?? requirement}';
  return HeimdallCondition(label, (item, project) {
    final passed = predicate.test(item, project) != negated;
    final message = passed ? (negated ? null : matchDescription) : failure;
    return HeimdallFindings(
      subject: item,
      passed: passed,
      findings: [
        if (message != null) HeimdallValidationInfo(filePath: item.sourcePath, line: item.line, message: '${item.name} $message'),
      ],
    );
  });
}
