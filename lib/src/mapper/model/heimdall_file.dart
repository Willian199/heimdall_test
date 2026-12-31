import 'package:analyzer/source/line_info.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';

/// Physical source snapshot, independent of its Dart syntax.
///
/// Stores the content, filesystem paths, package owner and offset-to-line data
/// captured during import. [HeimdallSourceFile] holds the corresponding parsed
/// AST and declaration collections; [compilationUnit] connects the two models.
///
/// Reading this model never rereads the file. The snapshot still describes the
/// imported content if the physical file changes or is removed afterward.
final class HeimdallFile {
  /// Captures the physical source inputs for the importer's assembly operation.
  ///
  /// The importer supplies normalized paths and content from the same parse as
  /// [lineInfo]. Line starts are copied into an immutable list, and [uri] is
  /// derived from [absolutePath]. The assembler attaches the parsed unit next.
  @internal
  HeimdallFile.imported({
    required this.absolutePath,
    required this.relativePath,
    required this.content,
    required this.package,
    required LineInfo lineInfo,
  }) : uri = Uri.file(absolutePath),
       lineInfo = LineInfo(List<int>.unmodifiable(lineInfo.lineStarts));

  /// Normalized absolute path in this snapshot.
  final String absolutePath;

  /// Path relative to the scan root.
  ///
  /// This is a normalized filesystem path, not necessarily package-relative:
  /// importing only `lib/src` makes that subtree the relative-path base.
  final String relativePath;

  /// Source text read once during import.
  ///
  /// Offsets in the associated AST and [lineInfo] refer to this exact string,
  /// rather than the current contents of [absolutePath].
  final String content;

  /// Package that owns this source file.
  final HeimdallPackage package;

  /// File URI derived from [absolutePath], including its platform path encoding.
  ///
  /// This identifies the physical snapshot location. It is not a Dart library's
  /// `package:` URI and does not establish library ownership for a part file.
  final Uri uri;

  /// Offset-to-line information from the same parse as [compilationUnit].
  ///
  /// Line starts are copied at construction so callers cannot mutate the
  /// importer's original list through this model.
  final LineInfo lineInfo;
  late final HeimdallSourceFile _compilationUnit;

  /// Dart unit attached before the snapshot is published.
  ///
  /// Repeated access returns the same [HeimdallSourceFile]; it does not parse
  /// the content or initialize that source's lazy declaration collections.
  HeimdallSourceFile get compilationUnit => _compilationUnit;

  /// Completes the reverse unit link once during import.
  ///
  /// [unit] must refer back to this physical file or an [ArgumentError] is thrown.
  /// The private `late final` link rejects a second assignment. The assembler
  /// must finish this step before a project can expose the file to queries.
  @internal
  void attachUnit(HeimdallSourceFile unit) {
    if (!identical(unit.file, this)) {
      throw ArgumentError('The source unit must own this physical file.');
    }

    _compilationUnit = unit;
  }
}
