import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';

/// A named, deferred architecture check.
///
/// Reading a rule's `check` preserves its description without evaluating it.
/// Invoke this object with a project to obtain the rule's report.
@immutable
class HeimdallCheck {
  /// Binds a declaration-time [description] to its deferred [check].
  const HeimdallCheck({
    required this.description,
    required HeimdallReport Function(HeimdallProject project) check,
  }) : _check = check;

  /// Description available before the check runs.
  final String description;

  final HeimdallReport Function(HeimdallProject project) _check;

  /// Evaluates this check against the supplied project.
  HeimdallReport call(HeimdallProject project) => _check(project);
}
