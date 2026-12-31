import 'package:heimdall_test/src/core.dart';
import 'package:heimdall_test/src/util/analysis/extension_reference_evaluation.dart';

/// Stateless entry points; no execution state survives a public query.
final class ExtensionReferenceIndex {
  /// Creates queries over the supplied immutable source inputs.
  ExtensionReferenceIndex(this._declaration, this._project);

  final HeimdallDeclaration _declaration;
  final HeimdallProject _project;

  /// Collects the source-only access index without resolution.
  /// Computes references with execution state confined to this operation.
  bool references(ExtensionDeclaration extension) => ExtensionReferenceEvaluation(_declaration, _project).references(extension);

  /// Resolves all implicit extension accesses in one operation. The returned
  /// result is consumed by the caller and is never retained by this index.
  /// [candidates] limits the returned extensions, while retaining all visible
  /// competitors when resolving an access to one of their members.
  Set<ExtensionDeclaration> referencedExtensions({Set<ExtensionDeclaration>? candidates}) =>
      ExtensionReferenceEvaluation(_declaration, _project).referencedExtensions(candidates: candidates);
}
