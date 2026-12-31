import 'package:heimdall_test/src/util/analysis/dependency_processor.dart';
import 'package:heimdall_test/src/util/enum/source_uri_kind.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Classifies a temporary resolution without looking up its branches again.
extension DirectiveResolutionExtension on DirectiveResolution {
  /// Includes SDK URIs and missing paths, excluding nonliteral branches.
  bool get hasExternalTarget => branches.any((branch) => branch.uri != null && branch.file == null);

  /// A conditional directive may also have a successfully resolved branch.
  bool get hasUnresolvedLocalTarget => branches.any((branch) {
    if (branch.file != null) {
      return false;
    }

    final kind = branch.uri?.uriKind;

    return kind == SourceUriKind.relative || kind == SourceUriKind.package;
  });
}
