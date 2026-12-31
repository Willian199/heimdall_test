import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/core/freeze/finding_paths.dart';
import 'package:heimdall_test/src/core/freeze/freeze_store.dart';
import 'package:test/test.dart';

import 'code_fixtures/finding_paths/cases.dart';

void main() {
  const importer = HeimdallFileImporter(useCache: false);
  const fixture = 'test/code_fixtures/finding_paths';
  final project = importer.importPath('$fixture/lib');

  for (final entry in pathCases) {
    final root = entry.root;
    test('normalizes absolute and relative finding paths at $root', () {
      final paths = FindingPaths.forRoots(packageRoot: root, scanRoot: '$root/lib');
      for (final input in ['$root/lib/legacy.dart', 'legacy.dart', r'.\legacy.dart', './src/../legacy.dart']) {
        expect(paths.relative(input), 'legacy.dart');
      }
      expect(paths.relative('$root/lib'), '.');
      expect(paths.scopeRoot, 'lib');
    });

    test('decodes file URIs without losing spaces or Unicode at $root', () {
      const file = 'lib/ação com espaço.dart';
      final paths = FindingPaths.forRoots(packageRoot: root, scanRoot: '$root/lib');
      final uri = Uri.file('$root/$file', windows: entry.windows);
      expect(paths.relative(uri.toString()), 'ação com espaço.dart');
    });

    test('normalization preserves distinct case-sensitive names at $root', () {
      final paths = FindingPaths.forRoots(packageRoot: root, scanRoot: '$root/lib');
      expect(paths.relative('Legacy.dart'), 'Legacy.dart');
      expect(paths.relative('legacy.dart'), 'legacy.dart');
    });

    test('rejects external host paths at $root', () {
      final paths = FindingPaths.forRoots(packageRoot: root, scanRoot: '$root/lib');
      expect(() => paths.relative(entry.external), throwsArgumentError);
      expect(() => paths.relative('../other/lib/a.dart'), throwsArgumentError);
      expect(() => paths.relative('$root/../app_other/lib/a.dart'), throwsArgumentError);
    });

    test('scan-relative paths survive checkout directory changes at $root', () {
      final paths = FindingPaths.forRoots(packageRoot: '$root/checkout-copy', scanRoot: '$root/checkout-copy/lib');
      expect(paths.relative('$root/checkout-copy/lib/legacy.dart'), 'legacy.dart');
      expect(paths.relative('legacy.dart'), 'legacy.dart');
      expect(paths.scopeRoot, 'lib');
      final broader = FindingPaths.forRoots(packageRoot: '$root/checkout-copy');
      expect(broader.relative('$root/checkout-copy/lib/legacy.dart'), 'lib/legacy.dart');
      expect(broader.scopeRoot, '.');
    });

    test('project-level locations have no individual file at $root', () {
      final paths = FindingPaths.forRoots(packageRoot: root, scanRoot: '$root/lib');
      final resolved = paths.resolve(root, findSource: true);
      expect(resolved.path, '.');
      expect(resolved.file, isNull);
      final externalScan = FindingPaths.forRoots(packageRoot: root, scanRoot: '$root/../other');
      expect(() => externalScan.scopeRoot, throwsArgumentError);
    });
  }

  test('stored paths must be normalized relative paths', () {
    for (final path in ['.', 'legacy.dart', 'lib/legacy.dart', 'src/.hidden.dart', 'src/.../legacy.dart']) {
      expect(FindingPaths.isRelativePath(path), isTrue);
    }
    for (final path in [
      null,
      '',
      '..',
      '../legacy.dart',
      '/app/lib/a.dart',
      'C:/app/lib/a.dart',
      r'app\lib\a.dart',
      'app/../other/a.dart',
      'app/lib/./a.dart',
      'app//lib/a.dart',
      'app/lib/a.dart/',
      'app/lib/a\u0000.dart',
    ]) {
      expect(FindingPaths.isRelativePath(path), isFalse, reason: '$path');
    }
    expect(FindingPaths.isRelativePath('.', allowRoot: false), isFalse);
  });

  test('snapshot lookup accepts absolute, relative and URI finding locations', () {
    final paths = FindingPaths(project);
    final file = project.fileByRelativePath('legacy.dart')!;
    for (final path in [file.absolutePath, 'legacy.dart', r'.\legacy.dart', Uri.file(file.absolutePath).toString()]) {
      final resolved = paths.resolve(path, findSource: true);
      expect(resolved.path, 'legacy.dart');
      expect(resolved.file, same(file));
    }
  });

  test('scope and finding paths share the imported spelling for nested sources', () {
    final nested = importer.importPath('test/importer_fixtures/freeze/with_extra/lib');
    final paths = FindingPaths(nested);
    final scope = FreezeScope.fromProject(nested, paths);
    expect(scope.root, 'lib');
    expect(scope.files, {'legacy.dart', 'extra/other.dart'});
    expect(scope.files.clear, throwsUnsupportedError);
    final other = nested.fileByRelativePath('extra/other.dart')!;
    for (final input in [other.absolutePath, other.relativePath, other.file.uri.toString(), r'extra\..\extra\other.dart']) {
      expect(paths.resolve(input, findSource: true), (path: 'extra/other.dart', file: other));
      expect(paths.resolve(input, findSource: false), (path: 'extra/other.dart', file: null));
    }
  });

  test('project lookups keep relative paths anchored to the scan root', () {
    final paths = FindingPaths(project);
    const relativeToWorkingDirectory = '$fixture/lib/legacy.dart';
    for (final input in [relativeToWorkingDirectory, 'missing.dart']) {
      expect(paths.resolve(input, findSource: true), (path: input, file: null));
    }
  });

  test('resolution preserves source visibility in either lookup order', () {
    for (final findSourceFirst in [false, true]) {
      final paths = FindingPaths.forRoots(packageRoot: project.packageRootPath, scanRoot: project.rootPath, files: project.files);
      final file = project.fileByRelativePath('legacy.dart')!;
      for (final path in [file.absolutePath, 'legacy.dart', Uri.file(file.absolutePath).toString()]) {
        for (final findSource in [findSourceFirst, !findSourceFirst, findSourceFirst]) {
          final resolved = paths.resolve(path, findSource: findSource);
          expect(resolved.path, 'legacy.dart');
          expect(resolved.file, findSource ? same(file) : isNull);
        }
      }
    }
  });

  test('independent imports resolve their own source content', () {
    const fixtureRoot = 'test/importer_fixtures/freeze';
    final before = importer.importPath('$fixtureRoot/original/lib');
    final after = importer.importPath('$fixtureRoot/shifted/lib');
    final beforePaths = FindingPaths(before);
    final afterPaths = FindingPaths(after);
    final beforeFile = beforePaths.resolve('legacy.dart', findSource: true).file!;
    final afterFile = afterPaths.resolve('legacy.dart', findSource: true).file!;
    expect(beforeFile, same(before.files.single));
    expect(afterFile, same(after.files.single));
    expect(afterFile.content, isNot(beforeFile.content));
    expect(beforePaths.resolve('legacy.dart', findSource: true).file, same(beforeFile));
    expect(afterPaths.resolve('legacy.dart', findSource: false).file, isNull);
  });

  test('project-level locations do not make outside-root file paths valid', () {
    final paths = FindingPaths(project);
    expect(paths.resolve(project.packageRootPath, findSource: true).path, '.');
    expect(paths.resolve(project.packageRootPath, findSource: false).path, '.');
    expect(() => paths.relative(project.packageRootPath), throwsArgumentError);
    for (final findSource in [false, true, false]) {
      expect(() => paths.resolve('../outside.dart', findSource: findSource), throwsArgumentError);
    }
  });

  test('source lookup preserves source spelling for Windows case aliases', () {
    final paths = FindingPaths(project);
    final file = project.fileByRelativePath('legacy.dart')!;
    final root = project.packageRootPath;
    final windows = root.startsWith(r'\\') || root.startsWith('//') || root.length > 1 && root[1] == ':';
    final resolved = paths.resolve('LEGACY.dart', findSource: true);
    if (windows) {
      expect(resolved.path, 'legacy.dart');
      expect(resolved.file, same(file));
      expect(paths.resolve('LEGACY.dart', findSource: false).path, resolved.path);
    } else {
      expect(resolved.path, 'LEGACY.dart');
      expect(resolved.file, isNull);
    }
  });

  test('file class and member checks preserve imported source paths', () {
    final reports = [
      Heimdall.files().should().notImportUriMatching(RegExp('^dart:mirrors')).check(project),
      Heimdall.classes().should().beFinal().check(project),
      Heimdall.methods().should().haveReturnType('String').check(project),
    ];
    for (final report in reports) {
      expect(report.findings.map((finding) => finding.filePath).toSet(), project.files.map((file) => file.absolutePath).toSet());
    }
  });

  test('project checks preserve the package root location', () {
    final rule = HeimdallRule<HeimdallProject>(
      selector: (project) => [project],
      predicate: HeimdallPredicate('all', (_, _) => true),
      condition: HeimdallCondition('custom', (project, _) => HeimdallFindings(subject: project, passed: false)),
    );
    expect(rule.check(project).findings.single.filePath, project.packageRootPath);
    expect(rule.condition.check(project, project).single.filePath, project.packageRootPath);
  });

  test('changing the import root does not change finding text', () {
    final rule = Heimdall.classes().should().beFinal();
    final broader = importer.importPath(fixture);
    expect(rule.check(broader).findings.map((finding) => finding.toString()), rule.check(project).findings.map((finding) => finding.toString()));
  });

  test('relative custom findings retain their line column and message', () {
    final rule = Heimdall.files().should().satisfy(
      HeimdallCondition(
        'custom',
        (file, _) => HeimdallFindings(
          subject: file,
          passed: false,
          findings: [
            const HeimdallValidationInfo(filePath: r'lib\legacy.dart', line: 1, column: 8, message: 'custom'),
          ],
        ),
      ),
    );
    for (final finding in rule.check(project).findings) {
      expect(finding.filePath, r'lib\legacy.dart');
      expect(finding.line, 1);
      expect(finding.column, 8);
      expect(finding.message, 'custom');
    }
  });

  test('ignore patterns match original finding paths', () {
    final legacy = project.fileByRelativePath('legacy.dart')!;
    final other = project.fileByRelativePath('other.dart')!;
    HeimdallConfiguration.addIgnoredViolationPattern('^${RegExp.escape(legacy.absolutePath)}:');
    try {
      final report = Heimdall.classes().should().beFinal().check(project);
      expect(report.findings.single.filePath, other.absolutePath);
    } finally {
      HeimdallConfiguration.clearIgnoredViolationPatterns();
    }
  });

  test('locationless findings remain locationless', () {
    final report = Heimdall.classes().that().haveTypeName('Missing').should().beFinal().check(project);
    expect(report.findings.single.filePath, isNull);
  });
}
