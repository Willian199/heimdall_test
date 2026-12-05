import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

/// Constructs types in the namespaces visible to a source declaration.
@internal
extension StaticTypeSourceExtension on CompilationUnitMember {
  /// Creates the receiver type using the declaration's own generic binders.
  TypeUse selfType({ReferenceLibrary? library}) {
    return TypeUse(
      name,
      [for (final parameter in declaredTypeParameters) TypeUse.forParameter(parameter, this, const {}, library: library)],
      false,
      this,
      library: library,
    );
  }

  /// Creates an intrinsic SDK type, respecting configured reference access.
  TypeUse sdkType(String name, HeimdallProject project, {List<TypeUse> arguments = const [], ReferenceLibrary? library}) {
    final importer = library?.importer ?? project.referenceLibrariesFor(project.declarationOf(this).file);
    final uri = const {'Future', 'FutureOr', 'Stream'}.contains(name) ? 'dart:async' : 'dart:core';
    return TypeUse(name, arguments, false, this, library: importer.library(uri));
  }
}
