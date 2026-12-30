import 'package:heimdall_test/src/core.dart';
import 'package:heimdall_test/src/util/analysis/type_name_query.dart';
import 'package:heimdall_test/src/util/extension_applicability.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';

/// Shared queries for [ExtensionDeclaration] nodes.
extension ExtensionDeclarationExtension on ExtensionDeclaration {
  /// Written receiver name, optionally restricted to its resolved declaration.
  Iterable<String> extendedTypeNames(HeimdallProject project, {TypeResolution? resolution, String? fromPackage}) sync* {
    final type = onClause?.extendedType;
    if (type == null) {
      return;
    }
    late final actual = TypeUse.fromAnnotation(annotation: type, source: this);
    if (resolution == null || resolution == TypeResolution.textual) {
      if (fromPackage == null || TypeAssignability.isFromPackage(actual, project, fromPackage)) {
        yield type.toSource();
      }
      return;
    }
    yield* TypeNameQuery(project, resolution, fromPackage).names(actual);
  }

  /// Infers extension arguments using the same nominal types, substitutions and
  /// assignability rules as class relationship queries. Unknown inference fails
  /// conservatively instead of treating unbound parameters as arbitrary types.
  ExtensionApplicability? applicabilityFor(
    CompilationUnitMember actualSource,
    String actual,
    HeimdallProject project,
  ) => TypeAssignability.applicabilityFor(this, actualSource, actual, project);
}
