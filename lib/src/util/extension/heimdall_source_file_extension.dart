import 'package:analyzer/source/line_info.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/directive_resolution_extension.dart';
import 'package:meta/meta.dart';

/// Direct file projections and parameterized queries over source-owned metadata.
/// Fixed syntax collections are retained in HeimdallSourceFile's lazy fields.
extension HeimdallSourceFileQueries on HeimdallSourceFile {
  /// Absolute file path.
  String get absolutePath => file.absolutePath;

  /// Path relative to the imported root.
  String get relativePath => file.relativePath;

  /// Source text loaded by `HeimdallFileImporter`.
  String get content => file.content;

  /// Physical source URI captured by the importer.
  Uri get uri => file.uri;

  /// Package owning this file, including when a scan contains nested packages.
  HeimdallPackage get package => file.package;

  /// Source line information produced by the analyzer.
  LineInfo get lineInfo => file.lineInfo;

  /// Returns the one-based line and column for [offset] inside this file.
  ///
  /// [offset] is a zero-based source offset, clamped to `0..content.length`.
  /// Unlike URI resolution queries, this only needs the source snapshot.
  CharacterLocation sourceLocationAt(int offset) => lineInfo.getLocation(offset.clamp(0, content.length));

  /// Written expressions belonging to one top-level declaration of this file.
  ///
  /// Reuses the same AST traversal as [expressions], including nested closures,
  /// defaults, and metadata. [declaration] must be one of the original nodes in
  /// [declarations]; another file's node or a nested node returns an empty list.
  /// Reuses the declaration's immutable source index.
  List<Expression> expressionsInDeclaration(CompilationUnitMember declaration) =>
      members.where((item) => identical(item.node, declaration)).firstOrNull?.expressions ?? const [];

  /// Stateless promotion queries over this model's imported syntax metadata.
  FlowPromotionIndex get flowPromotions => FlowPromotionIndex(promotionWrites);

  /// Finds written local type declarations without resolving imported namespaces.
  List<CompilationUnitMember>? libraryTypesNamed(String name) => libraryTypeModelsNamed(name)?.map((model) => model.node).toList();

  /// Keeps the original source models when resolving a local name across parts.
  @internal
  List<HeimdallDeclaration>? libraryTypeModelsNamed(String name) {
    if (!libraryTypeNames.contains(name)) {
      return null;
    }

    final types = [
      for (final unit in libraryUnits)
        for (final declaration in unit.members)
          if ((declaration.isTypeDeclaration || declaration.node is TypeAlias) && declaration.name == name) declaration,
    ];
    return types.isEmpty ? null : List.unmodifiable(types);
  }

  /// Whether this local library declares a type or alias with this written name.
  bool hasLibraryType(String name) => libraryTypeNames.contains(name);

  /// Imports resolved to an imported local file.
  ///
  /// [project] supplies this snapshot's URI resolution. A directive qualifies
  /// when any primary or conditional branch resolves to an imported file. The
  /// unmodifiable result can overlap [unresolvedLocalImports] and [externalImports].
  List<ImportDirective> resolvedImports(HeimdallProject project) =>
      List.unmodifiable(importDirectives.where((directive) => project.resolveDirective(directive).targetFiles.isNotEmpty));

  /// Relative or package imports that were not resolved to an imported file.
  ///
  /// [project] supplies the source set and package identity. Any unresolved local
  /// branch is sufficient, even when another branch resolves successfully.
  /// SDK imports are excluded. The returned list is unmodifiable.
  List<ImportDirective> unresolvedLocalImports(HeimdallProject project) =>
      List.unmodifiable(importDirectives.where((directive) => directive.isUnresolvedLocalDirective(project)));

  /// Imports that point outside the imported source set.
  ///
  /// [project] supplies resolved targets. Any branch without an imported target
  /// qualifies, including SDK and external package URIs. A directive may also
  /// appear in [resolvedImports]. The returned list is unmodifiable.
  List<ImportDirective> externalImports(HeimdallProject project) => List.unmodifiable(
    importDirectives.where((directive) => project.resolveDirective(directive).hasExternalTarget),
  );

  /// Exports resolved to an imported local file.
  ///
  /// Uses [project]'s resolved targets and includes directives with at least one
  /// imported URI branch. Returns an unmodifiable list.
  List<ExportDirective> resolvedExports(HeimdallProject project) =>
      List.unmodifiable(exportDirectives.where((directive) => project.resolveDirective(directive).targetFiles.isNotEmpty));

  /// Relative or package exports that were not resolved to an imported file.
  ///
  /// Uses [project]'s source set. Includes a directive if any local URI branch is
  /// unresolved, even when another resolves. Returns an unmodifiable list.
  List<ExportDirective> unresolvedLocalExports(HeimdallProject project) =>
      List.unmodifiable(exportDirectives.where((directive) => directive.isUnresolvedLocalDirective(project)));

  /// Exports that point outside the imported source set.
  ///
  /// Uses [project]'s resolved targets. Includes a directive if any URI branch
  /// lacks an imported target; this can overlap [resolvedExports]. Returns an
  /// unmodifiable list.
  List<ExportDirective> externalExports(HeimdallProject project) => List.unmodifiable(
    exportDirectives.where((directive) => project.resolveDirective(directive).hasExternalTarget),
  );

  /// Part directives resolved to imported part files.
  ///
  /// [project] supplies the imported source set. Files outside that snapshot are
  /// excluded even if their URI has a local path. Returns an unmodifiable list.
  List<PartDirective> resolvedParts(HeimdallProject project) =>
      List.unmodifiable(partDirectives.where((directive) => project.resolveDirective(directive).targetFiles.isNotEmpty));

  /// Part directives not resolved to imported part files.
  ///
  /// [project] supplies the imported source set. Returns an unmodifiable list
  /// of directives whose target is unavailable in that snapshot.
  List<PartDirective> unresolvedParts(HeimdallProject project) =>
      List.unmodifiable(partDirectives.where((directive) => project.resolveDirective(directive).targetFiles.isEmpty));

  /// Dependency directives resolved to imported local files.
  ///
  /// Uses [project]'s resolution of [dependencies]. At least one URI branch must
  /// target an imported file. The result is unmodifiable and includes resolved
  /// part-of directives, which describe ownership rather than reverse imports.
  List<Directive> resolvedDependencies(HeimdallProject project) =>
      List.unmodifiable(dependencies.where((directive) => project.resolveDirective(directive).targetFiles.isNotEmpty));

  /// Returns constructors, optionally restricted to the owner named [className].
  Iterable<ConstructorDeclaration> constructorsForClass({
    String? className,
  }) {
    if (className == null) {
      return constructors;
    }

    return members.where((owner) => owner.name == className).expand((owner) => owner.constructors);
  }

  /// Creates a finding at code after documentation/metadata or a custom [offset].
  HeimdallValidationInfo nodeFinding(
    AstNode node,
    String message, {
    int? offset,
  }) {
    final location = sourceLocationAt(offset ?? node.codeOffset);
    return HeimdallValidationInfo(
      filePath: absolutePath,
      line: location.lineNumber,
      column: location.columnNumber,
      message: message,
    );
  }
}
