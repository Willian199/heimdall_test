import 'package:heimdall_test/heimdall_test.dart';

/// Source projections and immutable analysis results of a canonical member.
extension HeimdallMemberQueries on HeimdallMember {
  /// Source location for [sourceOffset] inside the member file.
  /// [sourceOffset] is zero-based within the whole file, not relative to this
  /// member. The returned line and column are one-based.
  ({int line, int column}) sourceLocationAt(int sourceOffset) {
    final location = owner.unit.lineInfo.getLocation(sourceOffset);
    return (line: location.lineNumber, column: location.columnNumber);
  }

  /// Name of the declaration that owns this member.
  String get ownerName => owner.name;

  /// Absolute path of the source file.
  String get sourcePath => owner.sourcePath;

  /// Path relative to the imported root.
  String get relativePath => owner.relativePath;

  /// Direct field entries in returned list literals, excluding shadowed locals.
  Set<String> get returnedListFieldNames => returnAnalysis.returnedListFields;

  /// Direct field names included in every returned list of this member.
  Set<String> get returnedListFieldNamesInEveryReturn => returnAnalysis.returnedListFieldsInEveryReturn;

  /// Matching parameters forwarded to named arguments of a returned
  /// constructor in every return of this method.
  Set<String> get forwardedConstructorFieldNames => returnAnalysis.forwardedConstructorFields;
}
