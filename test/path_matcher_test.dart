import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  group('Simple segment matching and literal path equality', () {
    for (final scenario in <({String path, String pattern, bool matches})>[
      (path: 'data', pattern: 'data', matches: true),
      (path: 'features/login/data', pattern: 'data', matches: true),
      (path: 'data/user.dart', pattern: 'data', matches: true),
      (path: 'features/login/data/user.dart', pattern: 'data', matches: true),
      (path: 'database', pattern: 'data', matches: false),
      (path: 'database/user.dart', pattern: 'data', matches: false),
      (path: 'metadata.dart', pattern: 'data', matches: false),
      (path: 'domain/user.dart', pattern: 'data', matches: false),
      (path: 'domain/user.dart', pattern: 'domain/user.dart', matches: true),
      (path: 'features/login/domain/user.dart', pattern: 'domain/user.dart', matches: false),
      (path: 'domain/user.dart/extra', pattern: 'domain/user.dart', matches: false),
      (path: 'user.dart', pattern: 'user.dart', matches: true),
      (path: 'domain/user.dart', pattern: 'user.dart', matches: false),
      (path: 'domain/other_user.dart', pattern: 'user.dart', matches: false),
      (path: 'other_user.dart', pattern: 'user.dart', matches: false),
      (path: 'domain/models', pattern: 'domain/models', matches: true),
      (path: 'domain/models/user.dart', pattern: 'domain/models', matches: false),
      (path: 'features/domain/models/user.dart', pattern: 'domain/models', matches: false),
      (path: 'data/repository', pattern: 'data/repository', matches: true),
      (path: 'data/repository/user.dart', pattern: 'data/repository', matches: false),
      (path: 'data/repository/user_repository.dart', pattern: 'data/repository', matches: false),
      (path: 'features/login/data/repository', pattern: 'data/repository', matches: false),
      (path: 'features/login/data/repository/user.dart', pattern: 'data/repository', matches: false),
      (path: 'features/login/data/repository/user_repository.dart', pattern: 'data/repository', matches: false),
      (path: r'features\login\data\repository\user.dart', pattern: r'data\repository', matches: false),
      (path: 'data/./user.dart', pattern: 'data/user.dart', matches: true),
      (path: 'data/models/../user.dart', pattern: './data/user.dart', matches: true),
      (path: r'data\user.dart', pattern: 'data/user.dart', matches: true),
      (path: 'data/user.dart', pattern: r'data\user.dart', matches: true),
      (path: 'data/User.dart', pattern: 'data/user.dart', matches: false),
    ]) {
      test('${scenario.path} against ${scenario.pattern}', () {
        expect(pathMatches(scenario.path, scenario.pattern), scenario.matches);
      });
    }
  });

  test('a simple data pattern matches complete segments like ..data..', () {
    for (final path in [
      'data',
      'data/user.dart',
      'features/login/data/user.dart',
      'features/login/data',
      'database/user.dart',
      'metadata.dart',
      'features/login/metadata.dart',
      'domain/user.dart',
      'Data/user.dart',
    ]) {
      expect(pathMatches(path, 'data'), pathMatches(path, '..data..'), reason: path);
    }
  });

  group('Explicit directory and filename patterns', () {
    for (final scenario in <({String path, String pattern, bool matches})>[
      (path: 'data/user.dart', pattern: 'data/**', matches: true),
      (path: 'features/login/data/user.dart', pattern: 'data/**', matches: false),
      (path: 'data/user.dart', pattern: '**/data/**', matches: true),
      (path: 'features/login/data/user.dart', pattern: '**/data/**', matches: true),
      (path: 'features/login/database/user.dart', pattern: '**/data/**', matches: false),
      (path: 'user.dart', pattern: '**/user.dart', matches: true),
      (path: 'features/login/domain/user.dart', pattern: '**/user.dart', matches: true),
      (path: 'features/login/domain/other_user.dart', pattern: '**/user.dart', matches: false),
      (path: 'data/models/user.dart', pattern: 'data/*.dart', matches: false),
      (path: 'data/user.dart', pattern: 'data/**/*.dart', matches: true),
      (path: 'data/models/user.dart', pattern: 'data/**/*.dart', matches: true),
      (path: 'features/login/data/user.dart', pattern: '..data..', matches: true),
      (path: 'database/user.dart', pattern: '..data..', matches: false),
      (path: 'features/login/data/repository/user_repository.dart', pattern: '**/data/repository/**', matches: true),
    ]) {
      test('${scenario.path} against ${scenario.pattern}', () {
        expect(pathMatches(scenario.path, scenario.pattern), scenario.matches);
      });
    }
  });

  group('Literal patterns in public rules', () {
    late HeimdallProject project;

    setUpAll(() {
      project = const HeimdallFileImporter(useCache: false).importPath(
        'test/architecture_fixtures/layer_self_access/lib',
      );
      expect(project.parseErrors, isEmpty);
    });

    test('a file basename requires equality and does not select a nested file', () {
      final report = Heimdall.files().that().resideInPath('user.dart').should().exist().check(project);

      expect(report.checkedCount, 0);
      expect(report.findings.single.message, contains('predicate matched no items'));
    });

    test('a complete relative file path selects only that file', () {
      final report = Heimdall.files().that().resideInPath('domain/user.dart').should().exist().check(project);

      expect(report.checkedCount, 1);
      report.assertNoFindings();
    });

    test('class rules accept a complete relative file path', () {
      final report = Heimdall.classes().that().resideInPath('domain/user.dart').should().haveTypeName('User').check(project);

      expect(report.checkedCount, 1);
      report.assertNoFindings();
    });

    test('layer definitions accept literal fragments for directory contents', () {
      final builder = Heimdall.layers().layer('Domain').definedBy(['domain']);
      final rule = builder.asRule();

      expect(rule.check(project).checkedCount, 2);
      rule.check(project).assertNoFindings();

      builder.layer('Domain').definedBy(['domain/**']);
      final report = rule.check(project);
      expect(report.checkedCount, 2);
      report.assertNoFindings();
    });

    test('layer definitions can select individual files by path fragments', () {
      final report = Heimdall.layers()
          .layer('User')
          .definedBy(['domain/user.dart'])
          .layer('UserId')
          .definedBy(['domain/user_id.dart'])
          .whereLayer('User')
          .mayOnlyAccessLayers(['UserId'])
          .asRule()
          .check(project);

      expect(report.checkedCount, 2);
      report.assertNoFindings();
    });
  });

  test('barrel defaults select index.dart recursively using an explicit wildcard', () {
    final project = const HeimdallFileImporter(useCache: false).importPath('test/bug_audit_fixtures/lib/barrel');
    expect(project.parseErrors, isEmpty);

    final recursive = Heimdall.code().barrelFilesShouldOnlyExport().check(project);
    expect(recursive.checkedCount, 2);
    recursive.assertNoFindings();

    final literal = Heimdall.code().barrelFilesShouldOnlyExport(barrelPattern: 'index.dart').check(project);
    expect(literal.checkedCount, 1);
    literal.assertNoFindings();
  });
}
