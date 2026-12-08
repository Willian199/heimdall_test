import 'dart:async';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';

/// Result of executing a Heimdall rule.
///
/// The report states how many items were checked and which findings were found.
/// Tests usually call [assertNoFindings] to fail when a rule reports anything.
///
/// Example:
/// ```dart
/// Heimdall.classes()
///     .should()
///     .resideInPath('domain/**')
///     .check(project)
///     .assertNoFindings();
/// ```
final class HeimdallReport {
  /// Creates a rule execution report.
  const HeimdallReport({
    required this.description,
    required this.checkedCount,
    required this.findings,
    this.failOnEmptySelection = true,
  });

  /// Creates a report after selection checks and finding filtering or freezing.
  ///
  /// Copies the final [findings] into an unmodifiable list. Empty-selection
  /// failures have already been evaluated, so removing their findings must not
  /// recreate them during assertion.
  @internal
  factory HeimdallReport.evaluated({
    required String description,
    required int checkedCount,
    required List<HeimdallValidationInfo> findings,
    bool failOnEmptySelection = true,
  }) {
    return HeimdallReport(
      description: description,
      checkedCount: checkedCount,
      findings: List.unmodifiable(findings),
      failOnEmptySelection: failOnEmptySelection && (checkedCount != 0 || findings.isNotEmpty),
    );
  }

  /// Human-readable description of the executed rule.
  final String description;

  /// Number of items evaluated by the rule.
  ///
  /// Counts items accepted by the selection predicate, including passing items.
  /// One item can produce several findings. Project-wide rules such as slices
  /// count the project as one item, rather than counting files or graph edges.
  final int checkedCount;

  /// Findings reported by the rule.
  final List<HeimdallValidationInfo> findings;

  /// Whether empty selector or predicate results should be assertion failures.
  final bool failOnEmptySelection;

  /// `true` when at least one finding was reported.
  ///
  /// This inspects [findings] only. A manually constructed report with an empty
  /// selection can still fail [assertNoFindings] when empty selections are
  /// forbidden, even if this getter returns `false`.
  bool get hasFindings => findings.isNotEmpty;

  /// Throws [StateError] when findings are present.
  ///
  /// Also rejects an empty selection when the report and global configuration
  /// require at least one checked item. Reading a report does not assert it;
  /// call this method to enforce the result in a test.
  ///
  /// With [verbose], a successful assertion prints the description and checked
  /// count, and a failed assertion expands the diagnostics of each alternative.
  /// Failures always include the description, checked count and finding summaries.
  void assertNoFindings({bool verbose = false}) {
    if (findings.isEmpty && !_isEmptySelectionFailure) {
      if (verbose) {
        Zone.current.print('$description: $checkedCount items checked');
      }
      return;
    }
    final buffer = StringBuffer()
      ..writeln('Heimdall saw rule breaches: $description')
      ..writeln('Checked items: $checkedCount');
    if (_isEmptySelectionFailure) {
      buffer.writeln('Rule selected no items before evaluating conditions.');
    }
    if (findings.isEmpty) {
      throw StateError(buffer.toString());
    }
    buffer.writeln('Findings:');
    for (final finding in findings) {
      _writeFinding(buffer, finding, verbose: verbose);
    }
    throw StateError(buffer.toString());
  }

  bool get _isEmptySelectionFailure {
    return checkedCount == 0 && failOnEmptySelection && HeimdallConfiguration.failOnEmptySelection;
  }
}

void _writeFinding(
  StringBuffer buffer,
  HeimdallValidationInfo finding, {
  required bool verbose,
  String indent = '',
  HeimdallValidationInfo? parent,
}) {
  final sameLocation = parent != null && finding.filePath == parent.filePath && finding.line == parent.line && finding.column == parent.column;
  buffer.writeln('$indent- ${sameLocation ? finding.message : finding.toString()}');
  if (!verbose || finding.alternatives.isEmpty) {
    return;
  }
  buffer.writeln('$indent  Alternatives:');
  for (final alternative in finding.alternatives) {
    buffer.writeln('$indent    - ${alternative.description}');
    for (final detail in alternative.findings) {
      _writeFinding(buffer, detail, verbose: true, indent: '$indent      ', parent: finding);
    }
  }
}
