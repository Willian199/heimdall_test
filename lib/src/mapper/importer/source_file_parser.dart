import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/source/line_info.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:path/path.dart' as p;

/// Source text, recovered syntax and diagnostics captured by a single read.
///
/// Paths and line information describe the same `content` used to create `unit`.
/// `parseErrors` is immutable, and `package` preserves the discovery-time owner.
/// `ProjectAssembler` consumes this temporary record to create the physical
/// file and parsed source models. No declaration wrappers are created here.
typedef ParsedDartSource = ({
  String absolutePath,
  String relativePath,
  String content,
  HeimdallPackage package,
  CompilationUnit unit,
  LineInfo lineInfo,
  List<HeimdallParseError> parseErrors,
});

/// Parses one captured Dart source while preserving its original AST.
///
/// Discovery has already decided which files to accept and which package owns
/// them. This parser applies that package's language features and captures syntax
/// errors alongside the recovered AST, rather than rejecting malformed code.
///
/// `ProjectAssembler` turns the result into linked models. Parsing itself does
/// not resolve imports, infer types or initialize lazy declaration collections.
final class HeimdallSourceFileParser {
  /// Creates a parser without access to the filesystem.
  const HeimdallSourceFileParser();

  /// Parses the supplied snapshot using the owning package's language features.
  ParsedDartSource parse(String root, String absolutePath, String content, {required HeimdallPackage package}) {
    final result = parseString(
      content: content,
      path: absolutePath,
      featureSet: package.featureSet,
      throwIfDiagnostics: false,
    );

    final parseErrors = <HeimdallParseError>[];

    for (final error in result.errors) {
      final location = result.lineInfo.getLocation(error.offset);
      parseErrors.add(
        HeimdallParseError(
          message: error.message,
          line: location.lineNumber,
          column: location.columnNumber,
        ),
      );
    }

    return (
      absolutePath: absolutePath,
      relativePath: PathMatcher.normalizePath(p.relative(absolutePath, from: root)),
      content: content,
      package: package,
      unit: result.unit,
      lineInfo: result.lineInfo,
      parseErrors: List.unmodifiable(parseErrors),
    );
  }
}
