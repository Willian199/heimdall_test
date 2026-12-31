import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/analysis/type_name_query.dart';
import 'package:heimdall_test/src/util/analysis/written_type.dart';
import 'package:heimdall_test/src/util/extension/formal_parameter_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';

/// Stateless source operations; no computed result is retained.
abstract final class ParameterTypeProcessor {
  /// Matches parameter type names consistently across files, classes and members.
  /// An unqualified query accepts an import-prefixed outer type name.
  static bool parameterTypeNameMatches(String actual, String expected) {
    if (actual.matchesTypeName(expected)) {
      return true;
    }

    final genericStart = actual.indexOf('<');
    final head = genericStart < 0 ? actual : actual.substring(0, genericStart);
    final prefixEnd = head.startsWith('(') ? -1 : head.indexOf('.');
    return prefixEnd >= 0 && actual.substring(prefixEnd + 1).matchesTypeName(expected);
  }

  /// Filters indexed executable parameters by type and nullability policy.
  static List<FormalParameter> matchingParametersOfType(
    Iterable<FormalParameter> parameters,
    String typeName,
    HeimdallProject project, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return List.unmodifiable(
      _matchingParameters(parameters, typeName, project, resolution: resolution, fromPackage: fromPackage),
    );
  }

  /// Stops at the first parameter whose resolved type matches the query.
  static bool hasParameterOfType(
    Iterable<FormalParameter> parameters,
    String typeName,
    HeimdallProject project, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return _matchingParameters(
      parameters,
      typeName,
      project,
      resolution: resolution,
      fromPackage: fromPackage,
    ).isNotEmpty;
  }

  /// Scans each canonical declaration lazily, retaining its physical owner.
  static Iterable<FormalParameter> matchingDeclarationParameters(
    Iterable<HeimdallDeclaration> declarations,
    String typeName,
    HeimdallProject project, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) sync* {
    for (final declaration in declarations) {
      yield* _matchingParameters(
        declaration.executableParameters,
        typeName,
        project,
        resolution: resolution,
        fromPackage: fromPackage,
        declaration: declaration,
      );
    }
  }

  /// Matches static types in the declaring library, preserving parameter locations.
  static Iterable<FormalParameter> matchingAssignableParameters(
    Iterable<HeimdallDeclaration> declarations,
    String typeName,
    HeimdallProject project, {
    required bool allowDynamicDowncast,
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) sync* {
    if (resolution == TypeResolution.textual) {
      final written = WrittenType(typeName, fromPackage: fromPackage);
      for (final declaration in declarations) {
        yield* declaration.executableParameters.where(
          (parameter) => parameter.functionTypedSuffix == null && written.matchesAnnotation(parameter.type),
        );
      }
      return;
    }
    final resolver = project.staticTypes;
    for (final declaration in declarations) {
      late final matches = TypeAssignability.queryMatcher(
        TypeUse.query(text: typeName, source: declaration.node),
        project,
        allowDynamicDowncast: allowDynamicDowncast,
        resolution: resolution,
        fromPackage: fromPackage,
      );
      for (final parameter in declaration.executableParameters) {
        final actual = _parameterType(parameter, declaration.node, resolver, declaration);
        if (actual != null && matches(actual)) {
          yield parameter;
        }
      }
    }
  }

  static TypeUse? _parameterType(
    FormalParameter parameter,
    CompilationUnitMember source,
    StaticTypeResolver resolver,
    HeimdallDeclaration? declaration,
  ) {
    final owner = parameter.parent?.parent;
    return resolver.parameter(parameter, source, member: owner is ClassMember ? owner : null, owner: declaration);
  }

  static Iterable<FormalParameter> _matchingParameters(
    Iterable<FormalParameter> parameters,
    String typeName,
    HeimdallProject project, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
    HeimdallDeclaration? declaration,
  }) sync* {
    final resolver = project.staticTypes;

    final query = TypeNameQuery(project, resolution, fromPackage);
    bool matches(String actual) => parameterTypeNameMatches(actual, typeName);
    for (final parameter in parameters) {
      final source = declaration?.node ?? parameter.thisOrAncestorOfType<CompilationUnitMember>();
      if (source == null || resolution == TypeResolution.textual) {
        final written = parameter.declaredTypeName;
        if (fromPackage == null && written != null && matches(written)) {
          yield parameter;
        }
      } else if (query.matchesSignature(_parameterType(parameter, source, resolver, declaration), matches)) {
        yield parameter;
      }
    }
  }
}
