import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/analysis/static_call_resolver.dart';
import 'package:heimdall_test/src/util/extension/static_types/compilation_unit_member_extension.dart';
import 'package:heimdall_test/src/util/extension/type_use_extension.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

/// Operator lookup uses the same receiver, type arguments and extension scope as method calls.
@internal
mixin StaticOperatorResolver on StaticCallResolver {
  TypeUse? prefixType(String token, TypeUse? operand, CompilationUnitMember source, ReferenceLibrary? library) {
    if (token == '!') {
      return source.sdkType('bool', project, library: library);
    }
    if (operand == null) {
      return null;
    }
    final receiver = operand.expandedIn(project);
    final binary = switch (token) {
      '++' => '+',
      '--' => '-',
      _ => null,
    };
    // Dart refines int +/- int to int even though the SDK signature returns num.
    if (binary != null && receiver.isSdkType(project, 'int')) {
      return receiver;
    }
    return memberType(receiver, binary ?? token, operatorArity: binary == null ? 0 : 1, invocationSource: source, invocationLibrary: library);
  }

  TypeUse? binaryType(BinaryExpression value, CompilationUnitMember source, ReferenceLibrary? library) {
    final operation = value.operator.lexeme;
    if (const {'==', '!=', '&&', '||'}.contains(operation)) {
      return source.sdkType('bool', project, library: library);
    }
    final left = expression(value.leftOperand, source, library: library);
    final right = expression(value.rightOperand, source, library: library);
    return operationType(left, operation, right, source, library);
  }

  TypeUse? operationType(TypeUse? left, String operation, TypeUse? right, CompilationUnitMember source, ReferenceLibrary? library) {
    if (left == null || right == null) {
      return null;
    }
    final receiver = left.expandedIn(project);
    if (operation == '??') {
      return receiver.isSdkType(project, 'Null') ? right : hierarchy.commonType(receiver.withoutNull(), right);
    }

    // Only these dart:core operations refine the declared result using both operands.
    if (const {'+', '-', '*', '%'}.contains(operation)) {
      final numeric = receiver.numericTypeName(project);
      if (numeric != null) {
        final argument = right.expandedIn(project).numericTypeName(project);
        final result = switch ((numeric, argument)) {
          ('double', _) || (_, 'double') => 'double',
          ('int', 'int') => 'int',
          _ => 'num',
        };
        return source.sdkType(result, project, library: library);
      }
    }
    return memberType(receiver, operation, operatorArity: 1, invocationSource: source, invocationLibrary: library);
  }
}
