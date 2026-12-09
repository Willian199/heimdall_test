import 'package:heimdall_test/src/core/heimdall_validation_info.dart';
import 'package:heimdall_test/src/mapper/model/heimdall_project.dart';

/// Defines when a current finding matches a baseline occurrence.
///
/// Every mode compares the imported scan root, scan-relative path and diagnostic
/// ID (or message when no ID is supplied). Matching consumes occurrence counts.
enum FreezeAlgorithm {
  /// File, diagnostic, line and column must match.
  exactLocation,

  /// File and diagnostic must match, regardless of source position.
  ignoreLocation,

  /// Compares the trimmed source line in addition to path and diagnostic.
  sourceLine,

  /// Compares relevant syntax tokens; declaration bodies are excluded.
  ///
  /// The wrapper's whitespace and comment options control token normalization.
  tokens,

  /// Compares owning symbols and relevant expression or target identities.
  ///
  /// A changed declaration body does not change its owning symbol. Expression
  /// findings still include their target, so different calls remain distinct.
  structural,
}

/// Whether checking a frozen rule may remove resolved baseline entries.
enum FreezeUpdateMode {
  /// Compare without writing. A missing store is always an error.
  readOnly,

  /// Remove resolved occurrences only when analysis coverage is sufficient.
  ///
  /// The root must match and every originally scanned file must be present.
  /// Parse errors anywhere in the project and global ignores suspend pruning.
  pruneResolved,

  /// Remove resolved occurrences assuming the imported snapshot is complete.
  ///
  /// Files absent from the importer, including filtered files, are treated as
  /// removed. The saved scope is replaced with the current imported file set,
  /// even when finding entries are unchanged. No filesystem checks are made.
  /// The scan root must still match; parse errors and global ignores suspend
  /// pruning. New violations are never accepted automatically.
  pruneMissingFiles,
}

/// Behavior when the selected algorithm lacks the necessary source context.
enum FreezeIdentityFallback {
  /// Use file and diagnostic without source position for this finding instead.
  ignoreLocation,

  /// Use file, diagnostic, line and column for this finding instead.
  exactLocation,

  /// Throw rather than silently changing the matching algorithm.
  fail,
}

/// Stable IDs for custom rules whose display text is unsuitable for matching.
///
/// For example, use a diagnostic code instead of a message containing counts or
/// translated text. Omitted fields use the message and inferred AST ownership.
/// Supplied IDs must be nonempty; this object does not change the shown finding.
final class FreezeIdentity {
  /// Supplies stable diagnostic, symbol or target identities.
  const FreezeIdentity({this.diagnosticId, this.symbolId, this.targetId});

  /// Stable diagnostic code, replacing message text in the identity.
  final String? diagnosticId;

  /// Stable owning symbol for structural matching of custom findings.
  ///
  /// Located expressions still compare their inferred target unless [targetId]
  /// supplies one explicitly; replacing ownership does not erase target detail.
  final String? symbolId;

  /// Relevant target, such as an import URI or dependency endpoint.
  final String? targetId;
}

/// Supplies custom freeze metadata without altering the finding or snapshot.
///
/// Return null to use the standard source-based identity. Providers must be
/// deterministic; change the rule's identityVersion when their logic changes.
typedef FreezeIdentityProvider = FreezeIdentity? Function(HeimdallValidationInfo finding, HeimdallProject project);
