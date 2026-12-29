import 'package:heimdall_test/src/core/heimdall_validation_info.dart';
import 'package:heimdall_test/src/mapper/export.dart';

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
