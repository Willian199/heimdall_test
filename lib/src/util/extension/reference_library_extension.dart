import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';

/// Explicit source operations over namespace configuration.
extension ReferenceLibraryQueries on ReferenceLibrary {
  /// Reader backed by the owning project's external-source registry.
  ReferenceSourceReader get importer => registry.project.referenceLibraries;

  /// Canonical source models of this library and its parts.
  List<HeimdallSourceFile> get sourceFiles => importer.sourceFiles(uri);

  /// Package owning these files, or null for an unavailable library.
  HeimdallPackage? get package => sourceFiles.firstOrNull?.package;

  /// Reads the library and its parts with their physical source paths.
  List<ReferenceSource> readSources() => List.unmodifiable([for (final source in sourceFiles) (path: source.absolutePath, unit: source.unit)]);

  /// Read-only projection of the canonical parser units.
  List<CompilationUnit> get units => List.unmodifiable(sourceFiles.map((source) => source.unit));

  /// Class names declared in this library, excluding reexports.
  List<String> get types => List.unmodifiable([
    for (final source in sourceFiles)
      for (final declaration in source.unit.declarations.whereType<ClassDeclaration>()) declaration.namePart.typeName.lexeme,
  ]);

  /// Finds a declared class in the canonical sources, without a result cache.
  ClassDeclaration? typeNamed(String name) => classModelNamed(name)?.node as ClassDeclaration?;

  /// Finds the canonical class model, including declarations in library parts.
  @internal
  HeimdallDeclaration? classModelNamed(String name) {
    for (final source in sourceFiles) {
      for (final declaration in source.members) {
        if (declaration.node is ClassDeclaration && declaration.name == name) {
          return declaration;
        }
      }
    }

    return null;
  }

  /// Source identity within the owning project snapshot.
  Object syntaxIdentity(AstNode node) => (this, node.thisOrAncestorOfType<CompilationUnitMember>()?.name, node.offset, node.runtimeType);
}
