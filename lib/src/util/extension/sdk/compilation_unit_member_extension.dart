import 'package:heimdall_test/src/core.dart';

/// SDK queries for [CompilationUnitMember] nodes.
extension CompilationUnitMemberSdkExtension on CompilationUnitMember {
  /// Identifies SDK declarations read from the caller-configured libraries.
  ///
  /// Local/package homonyms and ambiguous references are not SDK types.
  String? sdkTypeName(String reference, HeimdallProject project) => _sdkType(reference, project)?.name;

  /// The visible SDK declaration, including its constructors and static methods.
  HeimdallDeclaration? sdkTypeModel(String reference, HeimdallProject project) => _sdkType(reference, project)?.model;

  ({String name, HeimdallDeclaration? model})? _sdkType(String reference, HeimdallProject project) {
    final pieces = reference.split('.');
    if (pieces.length > 2 || pieces.any((piece) => piece.isEmpty)) {
      return null;
    }
    final name = pieces.last;
    final prefix = pieces.length == 2 ? pieces.first : null;
    // Never is supplied by the compiler, without a declaration in the SDK AST.
    if (name == project.languageTypes.bottomName &&
        (prefix != null || declaredTypeParameterNamed(name) == null) &&
        project.referenceTypes.isIntrinsicVisible(this, name, 'dart:core', prefix: prefix)) {
      return (name: name, model: null);
    }
    final declarations = project.referenceTypes.visible(this, name, prefix: prefix);
    if (declarations.length != 1 || !(declarations.single.library?.uri.startsWith('dart:') ?? false)) {
      return null;
    }
    return (name: name, model: declarations.single.model);
  }
}
