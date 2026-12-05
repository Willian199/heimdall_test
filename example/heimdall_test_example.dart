import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

// This suite checks Heimdall's own lib/ tree. Run from the repository root:
// dart test example/heimdall_test_example.dart
// Expected result: all 8 tests pass.

abstract final class _RegexPatterns {
  static final pascalCase = RegExp(r'^[A-Z][A-Za-z0-9]*$');
}

void main() {
  group('Package architecture', () {
    late HeimdallProject project;

    setUpAll(() {
      project = const HeimdallFileImporter().importPath();
      expect(project.files, isNotEmpty);
      expect(project.fileByRelativePath('heimdall_test.dart'), isNotNull);
    });

    test('keeps source files parseable', () {
      Heimdall.code().shouldParse().check(project).assertNoFindings();
    });

    test('does not import dart:mirrors', () {
      Heimdall.code().shouldNotImportDartMirrors().check(project).assertNoFindings();
    });

    test('rejects relative import URIs', () {
      Heimdall.code().preferPackageImports().check(project).assertNoFindings();
    });

    test('checks public signatures under lib/src/library for dynamic', () {
      Heimdall.code().publicSignaturesShouldNotUseDynamic(pathPattern: 'src/library/**').check(project).assertNoFindings();
    });

    test('limits export URIs written in lib/heimdall_test.dart', () {
      Heimdall.code()
          .barrelFilesShouldOnlyExport(
            barrelPattern: 'heimdall_test.dart',
            allowedExportPatterns: ['src/*.dart', 'src/features/*_features/export.dart'],
          )
          .check(project)
          .assertNoFindings();
    });

    test('does not traverse parent directories in import URIs', () {
      Heimdall.dependencies().noFilesShouldDependOnUpperDirectories().check(project).assertNoFindings();
    });

    test('public type names under lib/src start uppercase and contain only ASCII letters and digits', () {
      Heimdall.classes()
          .that()
          .resideInPath('src/**')
          .and()
          .arePublic()
          .should()
          .haveTypeNameMatching(_RegexPatterns.pascalCase)
          .check(project)
          .assertNoFindings();
    });

    test('keeps source layers depending in the expected direction', () {
      // Paths are relative to lib/. Each layer needs at least one matching file.
      // An allowed list includes the source layer when internal access is allowed.
      // dart format off
      Heimdall.layers()
          .layer('Public').definedBy(['*.dart'])
          .layer('Core').definedBy(['src/core.dart', 'src/core/**', 'src/mapper/**'])
          .layer('Features').definedBy(['src/features/**'])
          .layer('Util').definedBy(['src/util/**'])
          .layer('Dsl').definedBy(['src/heimdall.dart'])
          .layer('Library').definedBy(['src/library_rules.dart', 'src/library/**'])
          .layer('Plugins').definedBy(['src/plugins.dart'])
          .whereLayer('Public').mayOnlyAccessLayers(['Core', 'Dsl', 'Library', 'Plugins', 'Features'])
          .whereLayer('Core').mayOnlyAccessLayers(['Core', 'Dsl', 'Features', 'Util'])
          .whereLayer('Features').mayOnlyAccessLayers(['Core', 'Dsl', 'Features', 'Util'])
          .whereLayer('Util').mayOnlyAccessLayers(['Core', 'Util'])
          .whereLayer('Dsl').mayOnlyAccessLayers(['Core', 'Dsl', 'Library', 'Features', 'Util'])
          .whereLayer('Library').mayOnlyAccessLayers(['Core', 'Dsl', 'Library', 'Features', 'Util'])
          .whereLayer('Plugins').mayOnlyAccessLayers(['Core'])
          .asRule()
          .as('package source layers')
          .check(project)
          .assertNoFindings();
      // dart format on
    });
  });
}
