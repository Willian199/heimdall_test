import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

/// Nested expressions share the current callback bindings and recursion guards.
@internal
abstract interface class StaticExpressionContext {
  HeimdallProject get project;

  StaticTypeHierarchy get hierarchy;

  TypeUse? expression(
    Expression value,
    CompilationUnitMember source, {
    ReferenceLibrary? library,
  });
}
