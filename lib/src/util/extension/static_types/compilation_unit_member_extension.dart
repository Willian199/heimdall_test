import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:meta/meta.dart';

/// Constructs types in the namespaces visible to a source declaration.
@internal
extension StaticTypeSourceExtension on CompilationUnitMember {
  /// Creates the receiver type using the declaration's own generic binders.
  TypeUse selfType(HeimdallProject project, {ReferenceLibrary? library, HeimdallDeclaration? owner}) {
    assert(owner == null || identical(owner.node, this), 'The model must own this declaration.');
    final parameters = (owner ?? project.declarationOf(this)).declaredTypeParameters;

    return TypeUse(
      name: name,
      arguments: [for (final parameter in parameters) TypeUse.forParameter(parameter: parameter, source: this, library: library)],
      source: this,
      library: library,
    );
  }

  /// Creates a primitive type in the permitted core namespace.
  TypeUse sdkType(String name, HeimdallProject project, {ReferenceLibrary? library}) {
    final importer = library?.importer ?? project.referenceLibrariesFor(project.unitOf(this));
    return TypeUse(name: name, source: this, library: importer.library('dart:core'));
  }
}
