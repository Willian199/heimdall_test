import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/importer_fixtures/basic_project');
  final file = project.fileByRelativePath('lib/src/domain/user.dart')!;

  tearDown(HeimdallConfiguration.clearIgnoredViolationPatterns);

  test('or reports one summary and preserves every diagnostic in its alternative', () {
    final details = [
      const HeimdallValidationInfo(message: 'first cause'),
      const HeimdallValidationInfo(message: 'second cause'),
    ];
    final condition = _failure<int>('A', details).or(_failure('B'));
    final finding = condition.check(3, project).single;

    expect(finding.message, 'should (A or B)');
    expect(finding.filePath, isNull);
    expect(finding.alternatives.map((alternative) => alternative.description), ['A', 'B']);
    expect(finding.alternatives.first.findings.map((detail) => detail.message), ['first cause', 'second cause']);
    expect(finding.alternatives.last.findings.single.message, 'should B');
    details.clear();
    expect(finding.alternatives.first.findings, hasLength(2));
    expect(finding.alternatives.clear, throwsUnsupportedError);
    expect(finding.alternatives.first.findings.clear, throwsUnsupportedError);
    expect(finding.withMessage('replacement').alternatives, finding.alternatives);
  });

  test('replacing a message preserves immutable snapshots of caller-owned alternatives', () {
    const detail = HeimdallValidationInfo(filePath: 'other.dart', line: 9, column: 2, message: 'cause');
    final details = [detail];
    final alternative = HeimdallFindingAlternative(description: 'alternative', findings: details);
    final alternatives = [alternative];
    final original = HeimdallValidationInfo.forSubject(file, 'original', alternatives: alternatives);
    final replacement = original.withMessage('replacement');
    details.clear();
    alternatives.clear();

    expect(original.message, 'original');
    expect(replacement.message, 'replacement');
    expect(replacement.filePath, file.absolutePath);
    expect(replacement.line, original.line);
    expect(replacement.column, original.column);
    for (final finding in [original, replacement]) {
      expect(finding.alternatives, [alternative]);
      expect(finding.alternatives.single.findings, [detail]);
      expect(finding.alternatives.clear, throwsUnsupportedError);
      expect(finding.alternatives.single.findings.clear, throwsUnsupportedError);
    }
  });

  for (final count in [1, 3]) {
    test('anyOf with $count alternatives reports one finding', () {
      final condition = HeimdallCondition.anyOf(
        [for (var index = 0; index < count; index++) _failure<int>('alternative $index')],
        description: 'satisfy an alternative',
      );
      final finding = condition.check(3, project).single;
      expect(finding.message, 'should satisfy an alternative');
      expect(finding.alternatives, hasLength(count));
    });
  }

  test('alternatives preserve successful evidence and stop at the first pass', () {
    var calls = 0;
    const evidence = HeimdallValidationInfo(filePath: 'matched.dart', line: 7, column: 4, message: 'match');
    final passing = HeimdallCondition<int>('pass', (item, _) {
      calls++;
      return HeimdallFindings(subject: item, passed: true, findings: const [evidence]);
    });
    final unreachable = HeimdallCondition<int>('unreachable', (_, _) => throw StateError('must not run'));

    for (final condition in [
      passing.or(unreachable),
      _failure<int>('fail').or(passing).or(unreachable),
      HeimdallCondition.anyOf([_failure<int>('fail'), passing, unreachable], failureMessage: (_) => throw StateError('must not run')),
    ]) {
      expect(condition.check(3, project), isEmpty);
      final inverted = condition.not().check(3, project).single;
      expect(inverted.filePath, evidence.filePath);
      expect(inverted.line, evidence.line);
      expect(inverted.column, evidence.column);
      expect(inverted.alternatives, isEmpty);
    }
    expect(calls, 6);
    expect(_failure<int>('A').or(_failure('B')).not().check(3, project), isEmpty);
  });

  test('invalid alternatives and evaluation exceptions are not swallowed', () {
    expect(() => HeimdallCondition<int>.anyOf([]), throwsArgumentError);
    final throwing = HeimdallCondition<int>('throw', (_, _) => throw StateError('evaluation failed'));
    expect(() => _failure<int>('A').or(throwing).check(3, project), throwsStateError);
  });

  test('and and allOf preserve independent failures inside and outside alternatives', () {
    final a = _failure<int>('A');
    final b = _failure<int>('B');
    final c = _failure<int>('C');
    expect(a.or(b).and(c).check(3, project), hasLength(2));
    expect(HeimdallCondition.allOf([a.or(b), c]).check(3, project), hasLength(2));
    final grouped = a.and(b).or(c).check(3, project).single;
    expect(grouped.alternatives.first.description, '(A and B)');
    expect(grouped.alternatives.first.findings.map((detail) => detail.message), ['should A', 'should B']);
    final nested = a.or(b).or(c).check(3, project).single;
    expect(nested.message, 'should ((A or B) or C)');
    expect(nested.alternatives.first.findings.single.alternatives, hasLength(2));
  });

  test('default anyOf and allOf descriptions preserve logical grouping', () {
    final a = _failure<int>('A');
    final b = _failure<int>('B');
    final c = _failure<int>('C');
    final d = _failure<int>('D');
    final alternatives = HeimdallCondition.anyOf([a, b]);
    expect(alternatives.and(c).or(d).check(3, project).single.message, 'should (((A or B) and C) or D)');
    expect(HeimdallCondition.allOf([alternatives, c]).or(d).check(3, project).single.message, 'should (((A or B) and C) or D)');
    expect(
      HeimdallCondition.anyOf([
        HeimdallCondition.allOf([a, b]),
        c,
      ]).description,
      '((A and B) or C)',
    );
    expect(HeimdallCondition.anyOf([a]).description, 'A');
    expect(HeimdallCondition.allOf([a]).description, 'A');
    expect(HeimdallCondition.anyOf([a, b], description: 'custom label').description, 'custom label');
  });

  test('path alternatives retain the actual path for classes, files and members', () {
    final reports = [
      Heimdall.classes().that().haveTypeName('User').should().resideInAnyPath(['data/**', 'repositories/**']).check(project),
      Heimdall.files().that().resideInPath(file.relativePath).should().resideInAnyPath(['data/**', 'repositories/**']).check(project),
      Heimdall.fields().that().haveName('id').should().resideInAnyPath(['data/**', 'repositories/**']).check(project),
    ];
    for (final report in reports) {
      expect(report.checkedCount, 1);
      final finding = report.findings.single;
      expect(finding.message, contains('should reside in any path data/**, repositories/** (actual: ${file.relativePath})'));
      expect(finding.filePath, file.absolutePath);
      expect(finding.alternatives, hasLength(2));
    }
    expect(reports.first.findings.single.message, startsWith('User should'));
    expect(reports.last.findings.single.message, startsWith('User.id should'));
    expect(reports.first.findings.single.line, 1);
    expect(reports.first.findings.single.column, 1);
    expect(reports.last.findings.single.line, 4);
  });

  test('fluent or and inverted entry points use the same evaluation semantics', () {
    final rule = Heimdall.classes().that().haveTypeName('User').should().extend('MissingBase').or().implement('MissingInterface');
    final finding = rule.check(project).findings.single;
    expect(finding.message, 'User should (extend MissingBase or implement MissingInterface)');
    expect(finding.alternatives, hasLength(2));

    final inverted = Heimdall.noClasses().that().haveTypeName('User').should().resideInAnyPath(['missing/**', file.relativePath]).check(project);
    expect(inverted.findings.single.message, startsWith('must not reside in any path'));
    expect(inverted.findings.single.alternatives, isEmpty);
    final none = HeimdallCondition.noneOf([_failure<int>('A').or(_failure('B'))]);
    expect(none.check(3, project), isEmpty);
  });

  test('verbose expands nested alternatives and retains different source locations', () {
    final left = _failure<HeimdallSourceFile>('A', [HeimdallValidationInfo(filePath: file.absolutePath, message: 'same location')]);
    final right = _failure<HeimdallSourceFile>('B', [
      const HeimdallValidationInfo(filePath: 'other.dart', line: 9, column: 2, message: 'other location'),
    ]);
    final finding = left.or(right).or(_failure('C')).check(file, project).single;
    final report = HeimdallReport(description: 'test alternatives', checkedCount: 1, findings: [finding]);
    const header = 'Heimdall saw rule breaches: test alternatives\nChecked items: 1\nFindings:\n';
    final summary = '- ${file.absolutePath}: should ((A or B) or C)\n';
    expect(finding.toString(), '${file.absolutePath}: should ((A or B) or C)');
    expect(report.assertNoFindings, throwsA(isA<StateError>().having((error) => error.message, 'message', '$header$summary')));
    expect(
      () => report.assertNoFindings(verbose: true),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          '$header$summary'
              '  Alternatives:\n'
              '    - (A or B)\n'
              '      - should (A or B)\n'
              '        Alternatives:\n'
              '          - A\n'
              '            - same location\n'
              '          - B\n'
              '            - other.dart:9:2: other location\n'
              '    - C\n'
              '      - should C\n',
        ),
      ),
    );
  });

  test('ignore patterns match the summary and suppress the whole group', () {
    final rule = Heimdall.files()
        .that()
        .resideInPath(file.relativePath)
        .should()
        .satisfy(
          _failure<HeimdallSourceFile>('A', const [HeimdallValidationInfo(message: 'child-only detail')]).or(_failure('B')),
        );
    HeimdallConfiguration.addIgnoredViolationPattern('child-only detail');
    final report = rule.check(project);
    expect(report.findings, hasLength(1));
    expect(report.findings.single.alternatives, hasLength(2));
    HeimdallConfiguration.addIgnoredViolationPattern(RegExp.escape(report.findings.single.toString()));
    rule.check(project).assertNoFindings(verbose: true);
  });
}

HeimdallCondition<T> _failure<T>(String description, [List<HeimdallValidationInfo> findings = const []]) {
  return HeimdallCondition(description, (item, _) => HeimdallFindings(subject: item, passed: false, findings: findings));
}
