/// Parse diagnostic captured while importing a Dart file.
///
/// Describes syntax problems from the same parse that produced the recovered
/// source AST. Parsing can therefore produce both a usable model and entries
/// here. Semantic diagnostics use [HeimdallAnalysisDiagnostic] instead.
/// Locations are one-based and refer to the imported source content.
final class HeimdallParseError {
  /// Creates a parse error with a message and source location.
  ///
  /// The parser converts its diagnostic offset to [line] and [column] before
  /// construction. Values are stored as supplied; this model does not reread
  /// source text or check that the location is within a particular file.
  const HeimdallParseError({
    required this.message,
    required this.line,
    required this.column,
  });

  /// Diagnostic message produced by the analyzer.
  final String message;

  /// One-based line number.
  final int line;

  /// One-based column number.
  final int column;

  /// Formats the diagnostic as `line:column: message` for display.
  ///
  /// File identity belongs to the containing source model, so the path is not
  /// included and the text should not be treated as a serialized diagnostic key.
  @override
  String toString() => '$line:$column: $message';
}

/// Semantic diagnostic captured while resolving a Dart file.
///
/// Stores the caller-supplied analyzer code, category, severity and source
/// location independently of parse diagnostics. The default file importer only
/// parses and does not populate these entries. Their presence is input data,
/// not evidence that this model ran semantic resolution itself.
final class HeimdallAnalysisDiagnostic {
  /// Creates a materialized analyzer diagnostic.
  ///
  /// [code], [severity] and [type] are preserved as supplied strings. [line] and
  /// [column] should be one-based locations in the associated imported content.
  /// Construction neither validates those values nor consults an analyzer session.
  const HeimdallAnalysisDiagnostic({
    required this.code,
    required this.message,
    required this.severity,
    required this.type,
    required this.line,
    required this.column,
  });

  /// Analyzer diagnostic code.
  final String code;

  /// Diagnostic message produced by the analyzer.
  final String message;

  /// Analyzer severity, such as `ERROR` or `WARNING`.
  final String severity;

  /// Analyzer diagnostic category.
  final String type;

  /// One-based line number.
  final int line;

  /// One-based column number.
  final int column;

  /// Formats `line:column [severity/code]: message` for display.
  ///
  /// The category and source path are omitted. Use the fields and owning source
  /// model when a rule needs structured matching or complete location identity.
  @override
  String toString() => '$line:$column [$severity/$code]: $message';
}
