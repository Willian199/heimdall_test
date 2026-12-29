import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/formal_parameter_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';

/// Stateless source operations; no computed result is retained.
abstract final class ParameterTypeProcessor {
  /// Matches parameter type names consistently across files, classes and members.
  /// An unqualified query accepts an import-prefixed outer type name.
  static bool parameterTypeNameMatches(String actual, String expected, {required bool strictNullability}) {
    if (actual.matchesTypeName(expected, strictNullability: strictNullability)) {
      return true;
    }

    final genericStart = actual.indexOf('<');
    final head = genericStart < 0 ? actual : actual.substring(0, genericStart);
    final prefixEnd = head.startsWith('(') ? -1 : head.indexOf('.');
    return prefixEnd >= 0 && actual.substring(prefixEnd + 1).matchesTypeName(expected, strictNullability: strictNullability);
  }

  /// Filters indexed executable parameters by type and nullability policy.
  static List<FormalParameter> matchingParametersOfType(
    Iterable<FormalParameter> parameters,
    String typeName,
    HeimdallProject project, {
    required bool strictNullability,
  }) {
    return List.unmodifiable(
      _matchingParameters(parameters, typeName, project, strictNullability: strictNullability),
    );
  }

  /// Stops at the first parameter whose resolved type matches the query.
  static bool hasParameterOfType(
    Iterable<FormalParameter> parameters,
    String typeName,
    HeimdallProject project, {
    required bool strictNullability,
  }) {
    return _matchingParameters(parameters, typeName, project, strictNullability: strictNullability).isNotEmpty;
  }

  /// Scans each canonical declaration lazily, retaining its physical owner.
  static Iterable<FormalParameter> matchingDeclarationParameters(
    Iterable<HeimdallDeclaration> declarations,
    String typeName,
    HeimdallProject project, {
    required bool strictNullability,
  }) sync* {
    for (final declaration in declarations) {
      yield* _matchingParameters(declaration.executableParameters, typeName, project, strictNullability: strictNullability, declaration: declaration);
    }
  }

  /// Matches static types in the declaring library, preserving parameter locations.
  static Iterable<FormalParameter> matchingAssignableParameters(
    Iterable<HeimdallDeclaration> declarations,
    String typeName,
    HeimdallProject project, {
    required bool allowDynamicDowncast,
  }) sync* {
    final resolver = project.staticTypes;
    for (final declaration in declarations) {
      late final matches = TypeAssignability.queryMatcher(
        TypeUse.query(text: typeName, source: declaration.node),
        project,
        allowDynamicDowncast: allowDynamicDowncast,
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
    required bool strictNullability,
    HeimdallDeclaration? declaration,
  }) sync* {
    final resolver = project.staticTypes;

    for (final parameter in parameters) {
      final source = declaration?.node ?? parameter.thisOrAncestorOfType<CompilationUnitMember>();
      final String? actual;

      if (source == null) {
        actual = parameter.declaredTypeName;
      } else {
        final type = _parameterType(parameter, source, resolver, declaration);
        actual = resolver.name(type);
      }

      if (actual != null && parameterTypeNameMatches(actual, typeName, strictNullability: strictNullability)) {
        yield parameter;
      }
    }
  }
}
