import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  const fixture = 'test/code_fixtures/external_registry';
  const root = '$fixture/app/lib';
  const alternate = '$fixture/changed/app/.dart_tool/package_config.json';
  const manifest = 'test/importer_fixtures/sdk_paths/explicit/lib/custom_libraries.json';
  const library = 'package:c/c.dart';
  const missing = '$fixture/missing.json';
  const importer = HeimdallFileImporter();

  tearDown(HeimdallFileImporter.clearCache);

  test('per-call permissions replace defaults for the whole snapshot and leave the importer unchanged', () {
    const nested = 'test/importer_fixtures/reference_readers/consumer';
    final offline = importer.importPath(nested, const ReferenceImportOptions.none());
    expect(offline.packages.length, greaterThan(1));
    expect(offline.packages.every((package) => identical(package.referenceOptions, offline.referenceOptions)), isTrue);
    expect(offline.externalPackages, isEmpty);
    expect(offline.referenceLibraries.library('dart:core'), isNull);
    expect(offline.files, isNotEmpty);
    final normal = importer.importPath(nested);
    expect(normal, isNot(same(offline)));
    expect(normal.externalPackages, contains('dart:core'));
    expect(const HeimdallFileImporter(referenceOptions: ReferenceImportOptions.none()).importPath(nested), same(offline));
  });

  test('empty selections skip both missing metadata files', () {
    final options = ReferenceImportOptions(sdkLibraries: [], sdkLibrariesPath: missing, packageConfigPath: missing);
    expect(importer.importPath(root, options).externalPackages, isEmpty);
  });

  test('the selected package configuration replaces discovery and participates in the cache key', () {
    final automatic = importer.importPath(root, ReferenceImportOptions(sdkLibraries: [], packageLibraries: [library]));
    final options = ReferenceImportOptions(sdkLibraries: [], packageLibraries: [library], packageConfigPath: alternate, sdkLibrariesPath: missing);
    final alternateProject = importer.importPath(root, options);
    expect(automatic.referenceLibraries.library(library)!.types, contains('Shared'));
    expect(alternateProject.referenceLibraries.library(library)!.types, ['Changed']);
    expect(alternateProject.externalPackages.keys, ['c']);
    expect(importer.importPath(root, options), same(alternateProject));
    expect(alternateProject.referenceLibraries.library('package:c/other.dart'), isNull);
  });

  test('an explicit SDK manifest binds only selected libraries without a package lookup', () {
    final options = ReferenceImportOptions(sdkLibraries: ['dart:sample'], sdkLibrariesPath: manifest, packageConfigPath: missing);
    final project = importer.importPath(root, options);
    expect(project.externalPackages.keys, ['dart:sample']);
    expect(project.referenceLibraries.library('dart:sample')!.types, ['CustomSdkType']);
    expect(project.referenceLibraries.library('dart:hidden'), isNull);
    expect(project.referenceLibraries.library('dart:core'), isNull);
  });

  test('missing explicit files fail during import even after a successful cached import', () {
    importer
      ..importPath(root, ReferenceImportOptions(sdkLibraries: [], packages: ['c']))
      ..importPath(root, ReferenceImportOptions(sdkLibraries: ['dart:sample'], sdkLibrariesPath: manifest));
    for (final options in [
      ReferenceImportOptions(sdkLibraries: [], packages: ['c'], packageConfigPath: missing),
      ReferenceImportOptions(sdkLibraries: ['dart:sample'], sdkLibrariesPath: missing),
    ]) {
      expect(() => importer.importPath(root, options), throwsA(isA<Exception>()));
    }
  });

  test('an explicit SDK directory and a separate SDK manifest cannot conflict', () {
    expect(() => ReferenceImportOptions(sdkPath: 'test/missing_sdk', sdkLibrariesPath: manifest), throwsArgumentError);
  });
}
