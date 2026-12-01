import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

// Run from the package root:
// dart test example/heimdall_test_example.dart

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

    test('uses package URIs for imports', () {
      Heimdall.code().preferPackageImports().check(project).assertNoFindings();
    });

    test('keeps public library signatures free of dynamic', () {
      Heimdall.code().publicSignaturesShouldNotUseDynamic(pathPattern: 'src/library/**').check(project).assertNoFindings();
    });

    test('public entrypoint exports only package API entrypoints', () {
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

    test('uses PascalCase for public types under src', () {
      Heimdall.classes()
          .that()
          .resideInPath('src/**')
          .and()
          .arePublic()
          .should()
          .satisfy(_havePascalCaseName())
          .as('public types should use PascalCase')
          .check(project)
          .assertNoFindings();
    });

    test('keeps source layers depending in the expected direction', () {
      // Every defined layer must match imported files. A missing path produces
      // a finding alongside dependency violations. For an optional layer, use
      // .layer('Optional').allowEmpty().definedBy(['optional/**']).
      // Register each name once, combining its patterns in one definedBy call.
      Heimdall.layers()
          .layer('Public')
          .definedBy(['*.dart'])
          .layer('Core')
          .definedBy(['src/core.dart', 'src/core/**', 'src/mapper/**'])
          .layer('Features')
          .definedBy(['src/features/**'])
          .layer('Util')
          .definedBy(['src/util/**'])
          .layer('Dsl')
          .definedBy(['src/heimdall.dart'])
          .layer('Library')
          .definedBy(['src/library_rules.dart', 'src/library/**'])
          .layer('Plugins')
          .definedBy(['src/plugins.dart'])
          .whereLayer('Public')
          .mayOnlyAccessLayers(['Core', 'Dsl', 'Library', 'Plugins', 'Features'])
          .whereLayer('Core')
          .mayOnlyAccessLayers(['Core', 'Dsl', 'Features', 'Util'])
          .whereLayer('Features')
          .mayOnlyAccessLayers(['Core', 'Dsl', 'Features', 'Util'])
          .whereLayer('Util')
          .mayOnlyAccessLayers(['Core', 'Util'])
          .whereLayer('Dsl')
          .mayOnlyAccessLayers(['Core', 'Dsl', 'Library', 'Features', 'Util'])
          .whereLayer('Library')
          .mayOnlyAccessLayers(['Core', 'Dsl', 'Library', 'Features', 'Util'])
          .whereLayer('Plugins')
          .mayOnlyAccessLayers(['Core'])
          .asRule()
          .as('package source layers')
          .check(project)
          .assertNoFindings();
    });
  });
}

HeimdallCondition<HeimdallDeclaration> _havePascalCaseName() {
  return HeimdallCondition('have PascalCase names', (item, project) {
    if (_RegexPatterns.pascalCase.hasMatch(item.name)) {
      return HeimdallFindings(
        subject: item,
        passed: true,
      );
    }

    final location = item.location;

    return HeimdallFindings(
      subject: item,
      passed: false,
      findings: [
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: location.lineNumber,
          column: location.columnNumber,
          message: '${item.name} should use PascalCase',
        ),
      ],
    );
  });
}
