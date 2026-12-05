import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  group('HeimdallCondition', () {
    final project = const HeimdallFileImporter(useCache: false).importPath('test/importer_fixtures/basic_project');
    final sourceFile = project.fileByRelativePath('lib/src/domain/user.dart')!;

    test('uses findings from condition results directly', () {
      final condition = HeimdallCondition<int>('be even', (item, _) {
        return HeimdallFindings(
          subject: item,
          passed: false,
          findings: const [
            HeimdallValidationInfo(message: 'custom even failure'),
          ],
        );
      });

      final findings = condition.check(3, project);

      expect(findings, hasLength(1));
      expect(findings.single.message, 'custom even failure');
    });

    for (final scenario in [
      (left: true, right: true, failures: <String>[]),
      (left: false, right: true, failures: ['left detail']),
      (left: true, right: false, failures: ['right detail']),
      (left: false, right: false, failures: ['left detail', 'right detail']),
    ]) {
      test('and preserves reports when left=${scenario.left} and right=${scenario.right}', () {
        final calls = <String>[];
        const leftDetail = HeimdallValidationInfo(filePath: 'left.dart', line: 7, column: 2, message: 'left detail');
        const rightDetail = HeimdallValidationInfo(filePath: 'right.dart', line: 9, column: 4, message: 'right detail');
        final left = HeimdallCondition<HeimdallSourceFile>('left', (item, _) {
          calls.add('left');
          return HeimdallFindings(subject: item, passed: scenario.left, findings: const [leftDetail]);
        });
        final right = HeimdallCondition<HeimdallSourceFile>('right', (item, _) {
          calls.add('right');
          return HeimdallFindings(subject: item, passed: scenario.right, findings: const [rightDetail]);
        });
        final condition = left.and(right);
        final report = Heimdall.files().that().resideInPath(sourceFile.relativePath).should().satisfy(condition).check(project);

        expect(calls, ['left', 'right']);
        expect(report.checkedCount, 1);
        expect(report.description, 'files that reside in path ${sourceFile.relativePath} should (left and right)');
        expect(report.findings.map((finding) => finding.message), scenario.failures);
        expect(report.findings, [
          if (scenario.failures.contains('left detail')) leftDetail,
          if (scenario.failures.contains('right detail')) rightDetail,
        ]);

        calls.clear();
        final inverted = Heimdall.noFiles().that().resideInPath(sourceFile.relativePath).should().satisfy(condition).check(project);
        expect(calls, ['left', 'right']);
        expect(inverted.checkedCount, 1);
        expect(inverted.description, 'no files that reside in path ${sourceFile.relativePath} should (left and right)');
        expect(
          inverted.findings.map((finding) => finding.toString()),
          scenario.failures.isEmpty ? ['left.dart:7:2: must not (left and right)', 'right.dart:9:4: must not (left and right)'] : <String>[],
        );
        expect(
          condition.not().check(sourceFile, project).map((finding) => finding.toString()),
          scenario.failures.isEmpty ? ['left.dart:7:2: should not (left and right)', 'right.dart:9:4: should not (left and right)'] : <String>[],
        );
      });
    }

    test('and retains generic failure diagnostics when a child provides no details', () {
      final left = HeimdallCondition<HeimdallSourceFile>('left', (item, _) => HeimdallFindings(subject: item, passed: false));
      final right = HeimdallCondition<HeimdallSourceFile>('right', (item, _) => HeimdallFindings(subject: item, passed: false));

      expect(left.and(right).check(sourceFile, project).map((finding) => finding.toString()), [
        '${sourceFile.absolutePath}: should left',
        '${sourceFile.absolutePath}: should right',
      ]);
    });

    test('DSL noneOf reports each child condition that passed', () {
      final result = Heimdall.files()
          .that()
          .resideInPath(sourceFile.relativePath)
          .should()
          .containNoSource([
            'class User',
            'missing snippet',
          ])
          .check(project);

      expect(result.findings, hasLength(1));
      expect(
        result.findings.single.message,
        'should not contain source "class User"',
      );
      expect(result.findings.single.filePath, sourceFile.absolutePath);
    });

    test('DSL not reports a violation when the wrapped condition passed', () {
      final result = Heimdall.files().that().resideInPath(sourceFile.relativePath).should().not().containSource('class User').check(project);

      expect(result.findings, hasLength(1));
      expect(
        result.findings.single.message,
        'should not contain source "class User"',
      );
      expect(result.findings.single.filePath, sourceFile.absolutePath);
    });

    test(
      'DSL class not reports a violation when the class condition passed',
      () {
        final classProject = const HeimdallFileImporter(
          useCache: false,
        ).importPath('test/importer_fixtures/basic_project');

        final result = Heimdall.classes().that().haveTypeName('User').should().not().bePublic().check(classProject);

        expect(result.checkedCount, 1);
        expect(result.findings, hasLength(1));
        expect(result.findings.single.message, 'should not be public');
        expect(
          result.findings.single.filePath?.replaceAll(r'\', '/'),
          endsWith('lib/src/domain/user.dart'),
        );
      },
    );
  });
}
