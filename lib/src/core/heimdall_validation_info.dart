import 'package:heimdall_test/heimdall_test.dart';

/// A finding produced by a Heimdall rule.
final class HeimdallValidationInfo {
  /// Creates a finding with an optional source location.
  const HeimdallValidationInfo({
    required this.message,
    this.filePath,
    this.line,
    this.column,
  }) : alternatives = const [];

  HeimdallValidationInfo._({
    required this.message,
    required this.alternatives,
    this.filePath,
    this.line,
    this.column,
  });

  /// Creates a finding with the source location of a Heimdall subject.
  ///
  /// Extracts [filePath], [line] and [column] from known subject types:
  /// - [HeimdallDeclaration] — class, enum, mixin, extension type
  /// - [HeimdallMember] — method, field, constructor
  /// - [HeimdallSourceFile] — file-level findings (no line/column)
  ///
  /// Unknown types produce a finding with [message] only and no location.
  /// Add new subject types here when new Heimdall rule families are introduced.
  factory HeimdallValidationInfo.forSubject(
    Object? subject,
    String message, {
    Iterable<HeimdallFindingAlternative> alternatives = const [],
  }) {
    final (filePath, line, column) = switch (subject) {
      HeimdallDeclaration() => (subject.sourcePath, subject.location.lineNumber, subject.location.columnNumber),
      HeimdallMember() => (subject.sourcePath, subject.location.lineNumber, subject.location.columnNumber),
      HeimdallSourceFile() => (subject.absolutePath, null, null),
      HeimdallProject() => (subject.packageRootPath, null, null),
      _ => (null, null, null),
    };
    return HeimdallValidationInfo._(
      filePath: filePath,
      line: line,
      column: column,
      message: message,
      alternatives: List.unmodifiable(alternatives),
    );
  }

  /// Problem description, without a formatted source location.
  ///
  /// Keep the source path and position in [filePath], [line] and [column].
  /// Contextual paths in the text should be relative for portable baselines.
  /// Freezing uses this text verbatim unless a custom identity provider supplies
  /// a [FreezeIdentity.diagnosticId] for presentation text that varies.
  final String message;

  /// Related file path, when available.
  final String? filePath;

  /// Related source line, when available.
  final int? line;

  /// Related source column, when available.
  final int? column;

  /// Failed alternatives explaining this finding, in evaluation order.
  ///
  /// These details are expanded by `assertNoFindings(verbose: true)` and do not
  /// count as separate report findings. [toString] includes only the summary.
  final List<HeimdallFindingAlternative> alternatives;

  /// Returns this finding with a different [message], preserving its details.
  HeimdallValidationInfo withMessage(String message) {
    return HeimdallValidationInfo._(
      filePath: filePath,
      line: line,
      column: column,
      message: message,
      alternatives: alternatives,
    );
  }

  @override
  String toString() {
    final location = filePath == null
        ? ''
        : line == null
        ? '$filePath: '
        : column == null
        ? '$filePath:$line: '
        : '$filePath:$line:$column: ';
    return '$location$message';
  }
}

/// Diagnostics explaining why one alternative of a condition failed.
final class HeimdallFindingAlternative {
  /// Captures the alternative's description and an immutable list of findings.
  HeimdallFindingAlternative({required this.description, required Iterable<HeimdallValidationInfo> findings})
    : findings = List.unmodifiable(findings);

  /// Description of the alternative condition.
  final String description;

  /// Failures within this alternative, including any nested disjunctions.
  final List<HeimdallValidationInfo> findings;
}
