import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/uri_extension.dart';

/// Collects written URI branches once for the owning source model.
///
/// Visits import, export, part and URI-based part-of directives in source order.
/// Named `part of` declarations carry a library name rather than a URI and are
/// excluded. Primary and conditional targets remain separate occurrences, with
/// the same parent directive retained for every branch.
///
/// Unlike directive resolution, collection does not normalize destinations,
/// inspect the filesystem or decide which conditional alternative is active.
final class SourceUriCollector {
  /// Creates a stateless source collector.
  ///
  /// Each [collect] call builds a fresh list. The source model's lazy field
  /// retains that result for URI policy checks over the imported snapshot.
  const SourceUriCollector();

  /// Validates only the occurrence's written syntax, without consulting files.
  bool isValid(HeimdallSourceUri source) => !source.target.contains(r'\') && source.uri?.sourcePathSegments != null;

  /// Calculates a relative lexical path from the occurrence's validated URI.
  Uri? relativeDestination(HeimdallSourceUri source) {
    final parsed = source.uri;
    return source.isValid && parsed != null && !parsed.hasScheme ? Uri.file(source.originPath).resolveUri(parsed) : null;
  }

  /// Preserves source order, repeated branches and original directive identities.
  ///
  /// [source]'s original directive order is retained, and each contributes its
  /// primary URI followed by conditional alternatives. Literals without a string
  /// value are skipped; malformed URI text with a readable literal is retained.
  /// Each occurrence uses the containing physical file's absolute origin path.
  List<HeimdallSourceUri> collect(HeimdallSourceFile source) {
    return List.unmodifiable([
      for (final directive in source.unit.directives)
        if (directive is UriBasedDirective || directive is PartOfDirective && directive.uri != null)
          for (final target in directive.targetUris) HeimdallSourceUri(directive, target, source.absolutePath),
    ]);
  }
}
