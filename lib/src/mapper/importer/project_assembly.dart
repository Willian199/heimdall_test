import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/mapper/importer/reference_source_importer.dart';
import 'package:heimdall_test/src/mapper/importer/source_file_parser.dart';
import 'package:meta/meta.dart';

/// Converts parsed sources into one project with canonical source ownership.
///
/// `HeimdallSourceFileParser` supplies content, syntax and diagnostics. Assembly
/// creates physical file/source pairs, connects their reverse links, and assigns
/// the owning project to its sources and packages before returning it.
///
/// Declaration models, internal members, package file lists and local library
/// associations remain lazy. The importer supplies the reference registry
/// and handles filesystem access and project-cache writes.
abstract final class ProjectAssembler {
  /// Builds a project from the accepted [sources] and their package instances.
  ///
  /// [rootPath] is the normalized absolute scan directory. [primaryPackage]
  /// supplies the project's default package identity even when no files were
  /// selected. Packages encountered in [sources] are also retained. Files are
  /// ordered by relative path, and content/AST/diagnostics are reused as parsed.
  ///
  /// [importOptions] and [referenceOptions] record the import configuration.
  /// The result has all direct ownership links initialized, but does not access
  /// lazy child or library collections to validate them. The file importer may
  /// cache this completed snapshot after the method returns.
  @internal
  static HeimdallProject assembleHeimdallProject({
    required String rootPath,
    required HeimdallPackage primaryPackage,
    required List<ParsedDartSource> sources,
    required ReferenceImportOptions referenceOptions,
    required List<ImportOption> importOptions,
  }) {
    final units = sources.map(createUnit).toList()..sort((left, right) => left.relativePath.compareTo(right.relativePath));
    final packages = _collectPackages(primaryPackage, sources);
    final project = HeimdallProject.imported(
      rootPath: rootPath,
      packageRootPath: primaryPackage.rootPath,
      packageName: primaryPackage.name,
      validationFiles: units.map((unit) => unit.file).toList(),
      packages: packages,
      referenceOptions: referenceOptions,
      createReferenceSources: ReferenceSourceImporter.importFor,
      importOptions: importOptions,
    );

    for (final package in packages) {
      package.attachProject(project);
    }

    for (final unit in units) {
      unit.attachProject(project);
    }

    return project;
  }

  /// Connects the source pair for either a local file or a declared reference.
  static HeimdallSourceFile createUnit(ParsedDartSource source) {
    final file = HeimdallFile.imported(
      absolutePath: source.absolutePath,
      relativePath: source.relativePath,
      content: source.content,
      package: source.package,
      lineInfo: source.lineInfo,
    );
    final unit = HeimdallSourceFile.imported(
      file: file,
      unit: source.unit,
      parseErrors: source.parseErrors,
    );
    file.attachUnit(unit);

    return unit;
  }

  static List<HeimdallPackage> _collectPackages(
    HeimdallPackage primaryPackage,
    List<ParsedDartSource> sources,
  ) => <HeimdallPackage>{primaryPackage, for (final source in sources) source.package}.toList();
}
