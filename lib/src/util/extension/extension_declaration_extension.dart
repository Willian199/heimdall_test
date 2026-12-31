import 'package:heimdall_test/src/core.dart';
import 'package:heimdall_test/src/util/analysis/type_name_query.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';
import 'package:heimdall_test/src/util/extension_applicability.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';

/// Shared queries for [ExtensionDeclaration] nodes.
extension ExtensionDeclarationExtension on ExtensionDeclaration {
  /// Match the receiver using the requested resolution mode.
  bool matchesExtendedType(HeimdallProject project, String expected, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    final type = onClause?.extendedType;
    if (type == null) {
      return false;
    }
    late final actual = TypeUse.fromAnnotation(annotation: type, source: this);
    if (resolution == TypeResolution.textual) {
      return type.toSource().matchesTypeName(expected);
    }
    return TypeNameQuery(project, resolution, fromPackage).matchesSignature(actual, (name) => name.matchesTypeName(expected));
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
