import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/relationships/heimdall_member_extension.dart';

/// Pairs each field requirement with its existing member projection.
final class FieldRelationship {
  /// Selects the names considered by this rule without storing any matches.
  const FieldRelationship(this._label, this._names);

  final String _label;
  final Set<String> Function(HeimdallMember) _names;

  /// Matches this field against a method or getter of its own declaration.
  bool matches(HeimdallMember field, String methodName) => field.fieldMatchesMethod(methodName, _names);

  /// Selects fields by the same relationship used for diagnostics.
  HeimdallPredicate<HeimdallMember> predicate(String methodName, {bool prohibited = false}) =>
      HeimdallPredicate('${prohibited ? 'not ' : ''}$_label $methodName', (item, _) => matches(item, methodName) != prohibited);

  /// Reports each missing variable at its own location.
  HeimdallCondition<HeimdallMember> condition(String methodName, {bool prohibited = false}) {
    final description = '${prohibited ? 'not ' : ''}$_label $methodName';
    return HeimdallCondition(description, (member, _) {
      if (!member.isField) {
        return HeimdallFindings(subject: member, passed: prohibited, findings: [HeimdallValidationInfo.forSubject(member, 'Expected a field')]);
      }
      return HeimdallFindings(
        subject: member,
        passed: matches(member, methodName) != prohibited,
        findings: [HeimdallValidationInfo.forSubject(member, '${member.ownerName}.${member.name} should $description')],
      );
    });
  }
}
