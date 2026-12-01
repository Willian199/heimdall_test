import 'dart:convert';
import 'dart:io';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:path/path.dart' as p;

/// Persists a baseline and reports findings that are absent from it.
///
/// On the first [check], a missing [storePath] is created from all current
/// findings, including an empty set. That first report still contains those
/// findings, so asserting it fails when there are violations. Later checks hide
/// unchanged baseline findings and continue reporting new ones on every run.
///
/// Fixed findings are removed from the baseline. If they reappear, they are new
/// findings. New violations are never added to an existing baseline automatically.
/// Calling [check] updates the file even when the report is not asserted.
///
/// Finding identity includes its package-relative file path, line, column and
/// message. Moving code or changing a diagnostic can therefore make a finding
/// new. Paths use `/` so an unchanged baseline can be shared between checkouts.
/// Use a separate store for each independently checked rule: each check removes
/// baseline entries that its wrapped rule no longer reports.
final class FreezingHeimdallRule<T> {
  /// Creates a freezing wrapper around [rule].
  const FreezingHeimdallRule(this.rule, {required this.storePath});

  /// Rule whose findings are frozen.
  final HeimdallRule<T> rule;

  /// JSON baseline file; a relative path is resolved from the working directory.
  ///
  /// Its parent directories are created on the first write. Stored findings use
  /// package-relative paths, independently of this file's location.
  final String storePath;

  /// Runs the wrapped rule and returns only new findings.
  ///
  /// If the store does not exist, all findings are new for this report and are
  /// saved for subsequent checks. With an existing store, only still-present
  /// known findings remain in the file. The returned report retains the wrapped
  /// rule's checked count; freezing filters findings, not selected items.
  HeimdallReport check(HeimdallProject project) {
    final report = rule.check(project);
    final storeExists = File(storePath).existsSync();
    final known = _readKnownFindings();
    final nextKnown = <String>{};
    final newFindings = <HeimdallValidationInfo>[];
    for (final finding in report.findings) {
      final key = _findingKey(finding, project);
      final isKnown = known.contains(key);
      if (!isKnown) {
        newFindings.add(finding);
      }
      if (!storeExists || isKnown) {
        nextKnown.add(key);
      }
    }

    if (!storeExists || !_setEquals(nextKnown, known)) {
      _writeKnownFindings(nextKnown);
    }

    return report.withFindings(
      newFindings,
      description: '${report.description} (frozen)',
    );
  }

  String _findingKey(HeimdallValidationInfo finding, HeimdallProject project) {
    final path = finding.filePath;
    return HeimdallValidationInfo(
      filePath: path == null ? null : p.relative(path, from: project.packageRootPath).replaceAll(r'\', '/'),
      line: finding.line,
      column: finding.column,
      message: finding.message,
    ).toString();
  }

  Set<String> _readKnownFindings() {
    final file = File(storePath);
    if (!file.existsSync()) {
      return {};
    }
    final decoded = jsonDecode(file.readAsStringSync());
    if (decoded is! List) {
      return {};
    }
    return decoded.whereType<String>().toSet();
  }

  void _writeKnownFindings(Set<String> findings) {
    final file = File(storePath);
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(findings.toList()..sort()),
    );
  }

  bool _setEquals(Set<String> left, Set<String> right) {
    return left.length == right.length && left.containsAll(right);
  }
}

/// Adds freezing support to every [HeimdallRule].
extension FreezingHeimdallRuleExtension<T> on HeimdallRule<T> {
  /// Freezes this rule using [storePath] as the violation store.
  ///
  /// The store is read or written by `check`, not by this method. On the first
  /// check, violations are saved but are still returned in the report. On later
  /// checks, unchanged stored violations are hidden and new violations still fail
  /// `assertNoFindings()`.
  ///
  /// ```dart
  /// Heimdall.classes()
  ///     .should()
  ///     .beFinal()
  ///     .freeze(storePath: '.heimdall/final_classes.json')
  ///     .check(project)
  ///     .assertNoFindings();
  /// ```
  ///
  /// Commit the reviewed baseline to share the known findings with the team.
  FreezingHeimdallRule<T> freeze({required String storePath}) {
    return FreezingHeimdallRule(this, storePath: storePath);
  }
}
