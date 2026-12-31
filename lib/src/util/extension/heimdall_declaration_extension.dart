import 'package:heimdall_test/heimdall_test.dart';

/// Path projections and position queries over a canonical declaration.
extension HeimdallDeclarationQueries on HeimdallDeclaration {
  /// Absolute path of the source file.
  String get sourcePath => unit.absolutePath;

  /// Source path relative to the imported root.
  String get relativePath => unit.relativePath;

  /// Source location for [sourceOffset] inside this declaration's file.
  /// [sourceOffset] is zero-based within the complete file; returned line and
  /// column numbers are one-based.
  ({int line, int column}) sourceLocationAt(int sourceOffset) {
    final location = unit.lineInfo.getLocation(sourceOffset);
    return (line: location.lineNumber, column: location.columnNumber);
  }
}
