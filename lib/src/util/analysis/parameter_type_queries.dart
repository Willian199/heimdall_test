import 'package:analyzer/dart/ast/visitor.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/formal_parameter_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Matches parameter type names consistently across files, classes and members.
/// An unqualified query accepts an import-prefixed outer type name.
bool parameterTypeNameMatches(String actual, String expected, {required bool strictNullability}) {
  if (actual.matchesTypeName(expected, strictNullability: strictNullability)) {
    return true;
  }
  final genericStart = actual.indexOf('<');
  final head = genericStart < 0 ? actual : actual.substring(0, genericStart);
  final prefixEnd = head.startsWith('(') ? -1 : head.indexOf('.');
  return prefixEnd >= 0 && actual.substring(prefixEnd + 1).matchesTypeName(expected, strictNullability: strictNullability);
}

/// Finds typed parameters inside the supplied AST roots without crossing scopes.
List<FormalParameter> matchingParametersOfType(
  Iterable<AstNode> roots,
  String typeName,
  HeimdallProject project, {
  required bool strictNullability,
}) {
  final finder = _ParameterFinder(typeName, project, strictNullability: strictNullability);
  for (final root in roots) {
    root.accept(finder);
  }
  return finder.matches;
}

final class _ParameterFinder extends RecursiveAstVisitor<void> {
  _ParameterFinder(this.typeName, this.project, {required this.strictNullability});

  final String typeName;
  final HeimdallProject project;
  final bool strictNullability;
  final matches = <FormalParameter>[];

  @override
  void visitFormalParameterList(FormalParameterList node) {
    // Function type annotations describe callable shapes; they do not declare
    // executable parameters that the enclosing file or class receives.
    if (node.parent is GenericFunctionType || node.parent is FunctionTypedFormalParameterSuffix) {
      return;
    }
    for (final parameter in node.parameters) {
      final owner = node.parent;
      final source = parameter.thisOrAncestorOfType<CompilationUnitMember>();
      final actual = source == null
          ? parameter.declaredTypeName
          : project.staticTypes.name(project.staticTypes.parameter(parameter, source, member: owner is ClassMember ? owner : null));
      if (actual == null) {
        continue;
      }
      if (parameterTypeNameMatches(actual, typeName, strictNullability: strictNullability)) {
        matches.add(parameter);
      }
    }
    super.visitFormalParameterList(node);
  }
}
