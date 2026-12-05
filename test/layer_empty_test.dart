import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

const _root = 'test/architecture_fixtures/layer_empty/lib';

void main() {
  late HeimdallProject project;
  late HeimdallProject empty;

  setUpAll(() {
    project = const HeimdallFileImporter(useCache: false).importPath(_root);
    // An empty snapshot is intentional here: importer exclusions remove every
    // source, so required and optional layers must handle the missing files.
    empty = HeimdallFileImporter(
      importOptions: [PathPredicateImportOption((_) => false)],
      useCache: false,
    ).importPath(_root);
    expect(project.parseErrors, isEmpty);
    expect(project.fileByRelativePath('domain/model.dart'), isNotNull);
    expect(empty.files, isEmpty);
  });

  tearDown(() {
    HeimdallConfiguration.failOnEmptySelection = true;
    HeimdallConfiguration.clearIgnoredViolationPatterns();
  });

  test('reports a typo even when another layer has declarations', () {
    final rule = Heimdall.layers().layer('Domain').definedBy(['domain/**']).layer('Data').definedBy(['dtaa/**']).asRule();
    expect(
      rule.check(project).findings.single.message,
      allOf(contains('Data'), contains('dtaa/**'), contains(project.rootPath)),
    );
    expect(() => rule.check(project).assertNoFindings(), throwsStateError);
  });

  test('aggregates all missing required layers', () {
    final rule = Heimdall.layers().layer('Data').definedBy(['data/**']).layer('UI').definedBy(['ui/**']).asRule();
    expect(rule.check(project).findings.map((finding) => finding.message), [contains('Layer "Data"'), contains('Layer "UI"')]);
  });

  test('contextual allowEmpty affects only its own deferred definition', () {
    final builder = Heimdall.layers();
    final optional = builder.layer('Data');
    final required = builder.layer('UI');
    optional.allowEmpty().definedBy(['data/**']);
    required.definedBy(['ui/**']);
    expect(
      builder.asRule().check(project).findings.single.message,
      allOf(contains('Layer "UI"'), isNot(contains('Layer "Data"'))),
    );
  });

  test('all optional layers can be empty without a generic selection failure', () {
    final report = Heimdall.layers()
        .layer('Data')
        .allowEmpty()
        .definedBy(['data/**'])
        .layer('UI')
        .allowEmpty()
        .definedBy(['ui/**'])
        .asRule()
        .check(empty);
    expect(report.checkedCount, 1);
    expect(report.hasFindings, isFalse);
    report.assertNoFindings();
  });

  test('a required layer fails on an empty imported project', () {
    final rule = Heimdall.layers().layer('Domain').definedBy(['domain/**']).asRule();
    expect(rule.check(empty).findings.single.message, contains('Layer "Domain"'));
  });

  test('empty pattern lists require explicit allowEmpty', () {
    final builder = Heimdall.layers().layer('Domain').definedBy([]);
    final rule = builder.asRule();
    expect(rule.check(empty).findings.single.message, contains('Patterns: []'));
    Heimdall.layers().layer('Domain').allowEmpty().definedBy([]).asRule().check(empty).assertNoFindings();
  });

  test('files with only exports satisfy a required layer', () {
    final barrel = HeimdallFileImporter(
      importOptions: [PathPredicateImportOption((path) => path.endsWith('index.dart'))],
      useCache: false,
    ).importPath(_root);
    expect(barrel.files.single.exportDirectives, hasLength(1));
    expect(barrel.declarations, isEmpty);
    final report = Heimdall.layers().layer('Domain').definedBy(['domain/**']).asRule().check(barrel);
    expect(report.checkedCount, 1);
    report.assertNoFindings();
  });

  test('an empty Dart file also satisfies a required layer', () {
    final snapshot = HeimdallFileImporter(
      importOptions: [PathPredicateImportOption((path) => path.endsWith('empty.dart'))],
      useCache: false,
    ).importPath(_root);
    expect(snapshot.files, hasLength(1));
    expect(snapshot.declarations, isEmpty);
    final report = Heimdall.layers().layer('Domain').definedBy(['domain/**']).asRule().check(snapshot);
    expect(report.checkedCount, 1);
    report.assertNoFindings();
  });

  test('one matching pattern is sufficient in a union', () {
    Heimdall.layers().layer('Domain').definedBy(['missing/**', 'domain/**']).asRule().check(project).assertNoFindings();
  });

  test('overlapping required layers preserve first-match assignment', () {
    final report = Heimdall.layers().layer('Domain').definedBy(['domain/**']).layer('Fallback').definedBy(['**']).asRule().check(project);
    expect(report.checkedCount, 1);
    report.assertNoFindings();
  });

  test('existing rules see new required and optional layer definitions', () {
    final builder = Heimdall.layers().layer('Domain').definedBy(['domain/**']);
    final rule = builder.asRule();
    rule.check(project).assertNoFindings();
    builder.layer('Required').definedBy(['missing/**']);
    expect(rule.check(project).findings.single.message, contains('Layer "Required"'));
    builder.layer('Optional').allowEmpty().definedBy(['other-missing/**']);
    expect(rule.check(project).checkedCount, 1);
    expect(rule.check(project).findings.single.message, contains('Layer "Required"'));
  });

  test('caller mutations cannot change registered layer patterns', () {
    final patterns = ['domain/**'];
    final rule = Heimdall.layers().layer('Domain').definedBy(patterns).asRule();
    rule.check(project).assertNoFindings();

    patterns
      ..clear()
      ..add('missing/**');

    rule.check(project).assertNoFindings();
  });

  test('rejects a duplicate deferred definition and preserves the original optional layer', () {
    final builder = Heimdall.layers();
    final first = builder.layer('Domain');
    final duplicate = builder.layer('Domain');
    first.allowEmpty().definedBy(['missing/**']);
    final rule = builder.asRule();

    expect(() => duplicate.definedBy(['other-missing/**']), throwsArgumentError);

    rule.check(empty).assertNoFindings();
  });

  test('a rejected optional duplicate cannot make the original required layer optional', () {
    final builder = Heimdall.layers();
    final first = builder.layer('Domain');
    final duplicate = builder.layer('Domain');
    first.definedBy(['missing/**']);
    final rule = builder.asRule();

    expect(() => duplicate.allowEmpty().definedBy(['other-missing/**']), throwsArgumentError);

    expect(rule.check(empty).findings.single.message, contains('Patterns: [missing/**]'));
  });

  test('the same definition cannot register paths twice', () {
    final builder = Heimdall.layers();
    final definition = builder.layer('Domain')..definedBy(['domain/**']);
    final rule = builder.asRule();

    expect(() => definition.definedBy(['missing/**']), throwsArgumentError);

    rule.check(project).assertNoFindings();
  });

  test('a failed redefinition of the same object cannot make a required layer optional', () {
    final builder = Heimdall.layers();
    final definition = builder.layer('Domain')..definedBy(['missing/**']);
    final rule = builder.asRule();
    expect(() => definition.allowEmpty().definedBy(['domain/**']), throwsArgumentError);
    expect(rule.check(empty).findings.single.message, contains('Layer "Domain"'));
    expect(rule.check(empty).findings.single.message, contains('Patterns: [missing/**]'));
  });

  test('checks each project independently instead of caching matches', () {
    final rule = Heimdall.layers().layer('Domain').definedBy(['domain/**']).asRule();
    rule.check(project).assertNoFindings();
    expect(rule.check(empty).findings.single.message, contains('Layer "Domain"'));
    rule.check(project).assertNoFindings();
  });

  test('optional status does not leak across builders', () {
    Heimdall.layers().layer('Domain').allowEmpty().definedBy(['domain/**']).asRule().check(empty).assertNoFindings();
    final required = Heimdall.layers().layer('Domain').definedBy(['domain/**']).asRule();
    expect(required.check(empty).findings.single.message, contains('Layer "Domain"'));
  });

  test('global and rule allowEmpty cannot hide a required layer typo', () {
    HeimdallConfiguration.failOnEmptySelection = false;
    final rule = Heimdall.layers().layer('Domain').definedBy(['domian/**']).asRule().allowEmpty();
    expect(rule.check(project).findings.single.message, contains('domian/**'));
  });

  test('dependency scope does not disable required-layer validation', () {
    final builder = Heimdall.layers().layer('Domain').definedBy(['domian/**']);
    expect(builder.consideringOnlyDependenciesInLayers().asRule().check(project).findings.single.message, contains('domian/**'));
    expect(builder.consideringAllDependencies().asRule().check(project).findings.single.message, contains('domian/**'));
  });

  test('optional populated layers still enforce dependency restrictions', () {
    final snapshot = const HeimdallFileImporter(useCache: false).importPath(
      'test/architecture_fixtures/layer_issues/repeated_type/lib',
    );
    final report = Heimdall.layers()
        .layer('UI')
        .allowEmpty()
        .definedBy(['ui/**'])
        .layer('Domain')
        .definedBy(['domain/**'])
        .whereLayer('UI')
        .mayNotAccessAnyLayer()
        .asRule()
        .check(snapshot);
    expect(report.checkedCount, 1);
    expect(report.findings.single.message, contains('Profile in layer UI may not access Domain'));
  });

  test('unfinished definitions do not register paths', () {
    final builder = Heimdall.layers().layer('Domain').definedBy(['domain/**']);
    builder.layer('Unfinished').allowEmpty();
    builder.asRule().check(project).assertNoFindings();
  });

  test('an unconfigured builder fails instead of silently passing', () {
    expect(Heimdall.layers().asRule().check(project).findings.single.message, contains('No layers have been defined'));
  });

  test('empty layer findings follow ignored violation patterns', () {
    final rule = Heimdall.layers().layer('Domain').definedBy(['domian/**']).asRule();
    HeimdallConfiguration.addIgnoredViolationPattern('Layer "Domain" matched no imported files');
    rule.check(project).assertNoFindings();
  });

  test('rule copies preserve empty layer findings', () {
    final rule = Heimdall.layers().layer('Domain').definedBy(['domian/**']).asRule();
    for (final copy in [rule.because('architecture'), rule.as('layers'), rule.allowEmpty(), rule.failOnEmpty(false)]) {
      expect(copy.check(project).findings.single.message, contains('domian/**'));
    }
  });

  test('missing layers and dependency violations are reported together', () {
    final snapshot = const HeimdallFileImporter(useCache: false).importPath(
      'test/architecture_fixtures/layer_issues/repeated_type/lib',
    );
    final report = Heimdall.layers()
        .layer('UI')
        .definedBy(['ui/**'])
        .layer('Domain')
        .definedBy(['domain/**'])
        .layer('Missing')
        .definedBy(['missing/**'])
        .whereLayer('UI')
        .mayNotAccessAnyLayer()
        .asRule()
        .check(snapshot);
    expect(report.findings, hasLength(2));
    expect(report.findings.first.message, contains('Layer "Missing"'));
    final dependency = report.findings.last;
    expect(dependency.message, contains('Profile in layer UI may not access Domain'));
    expect(dependency.filePath, snapshot.fileByRelativePath('ui/profile.dart')!.absolutePath);
    expect(dependency.line, 1);
  });
}
