import 'package:analyzer/dart/ast/visitor.dart';
import 'package:heimdall_test/heimdall_test.dart';

/// Collects executable parameter syntax once, excluding function-type shapes.
///
/// A declaration may contain methods, constructors, local functions and closures.
/// Their formal parameters are occurrences of executable declarations. Parameters
/// inside a written function type describe a callable shape instead and are not
/// counted as parameters received by the enclosing declaration's executable code.
final class ExecutableParameterCollector {
  /// Creates a stateless collector.
  ///
  /// Each call traverses its input independently. The declaration model's lazy
  /// field is responsible for retaining and reusing the immutable result.
  const ExecutableParameterCollector();

  /// Collects original executable parameters throughout [declaration]'s subtree.
  ///
  /// Preserves visitor order, including nested executable declarations. Skips
  /// formal lists owned by generic function types or function-typed parameter
  /// suffixes. No parameter types are inferred or import names resolved here.
  List<FormalParameter> collect(CompilationUnitMember declaration) {
    final visitor = _ExecutableParameters();
    declaration.accept(visitor);
    return List.unmodifiable(visitor.parameters);
  }
}

/// Tracks executable parameter lists while excluding function-type subtrees.
///
/// Skipping a type-shape list also skips its descendants, preventing nested type
/// signatures from being mistaken for executable declarations in the result.
final class _ExecutableParameters extends RecursiveAstVisitor<void> {
  final parameters = <FormalParameter>[];

  @override
  void visitFormalParameterList(FormalParameterList node) {
    if (node.parent is GenericFunctionType || node.parent is FunctionTypedFormalParameterSuffix) {
      return;
    }

    parameters.addAll(node.parameters);
    super.visitFormalParameterList(node);
  }
}
