import 'package:heimdall_test/src/core.dart';
import 'package:meta/meta.dart';

/// Tracks active recursive comparisons during one assignability query.
@internal
final class AssignabilityPath {
  AssignabilityPath({this.requireResolvedNames = false, this.unconstrainedArguments = const {}});

  final bool requireResolvedNames;
  final Set<TypeParameter> unconstrainedArguments;
  final comparisons = <(String, String)>{};
  final parents = <(ReferenceTypeDeclaration, String)>{};
}
