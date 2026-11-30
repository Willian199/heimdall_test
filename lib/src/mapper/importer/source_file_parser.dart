import 'dart:io';

import 'package:analyzer/dart/analysis/features.dart';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:path/path.dart' as p;

/// Parses one Dart source file while retaining its original analyzer nodes.
final class HeimdallSourceFileParser {
  /// Creates a source file parser.
  const HeimdallSourceFileParser();

  /// Reads and parses [file] with the language features in [featureSet].
  ///
  /// [root] is the absolute scan root used to compute the returned relative
  /// path; [file] is a discovered Dart source file. Syntax diagnostics are
  /// preserved as parse errors instead of being thrown. Filesystem errors
  /// propagate to the caller. This method does not resolve imports or types.
  /// [package] retains the file's package identity for later URI queries.
  HeimdallSourceFile parse(
    String root,
    File file, {
    required FeatureSet featureSet,
    HeimdallPackage? package,
  }) {
    final absolutePath = p.normalize(p.absolute(file.path));
    final relativePath = normalizePath(p.relative(absolutePath, from: root));
    final content = file.readAsStringSync();
    final result = parseString(
      content: content,
      path: absolutePath,
      featureSet: featureSet,
      throwIfDiagnostics: false,
    );
    return HeimdallSourceFile(
      package: package,
      absolutePath: absolutePath,
      relativePath: relativePath,
      content: content,
      directives: result.unit.directives,
      declarations: result.unit.declarations,
      dependencies: result.unit.directives.where((directive) => directive.isDependencyDirective).toList(),
      parseErrors: result.errors.map((error) {
        final location = result.lineInfo.getLocation(error.offset);
        return HeimdallParseError(
          message: error.message,
          line: location.lineNumber,
          column: location.columnNumber,
        );
      }).toList(),
      unit: result.unit,
      lineInfo: result.lineInfo,
    );
  }
}
