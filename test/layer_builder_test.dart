import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/library/layers.dart' as layer_entrypoint;
import 'package:test/test.dart';

void main() {
  late HeimdallProject project;

  setUpAll(() {
    project = const HeimdallFileImporter(useCache: false).importPath(
      'test/architecture_fixtures/layer_issues/repeated_type/lib',
    );
    expect(project.parseErrors, isEmpty);
  });

  test('keeps deferred definition and gate steps attached to their own layer', () {
    final builder = layer_entrypoint.heimdallLayers();
    final ui = builder.layer('UI');
    final domain = builder.layer('Domain');
    ui.definedBy(['ui/**']);
    domain.definedBy(['domain/**']);

    final uiGate = builder.whereLayer('UI');
    final domainGate = builder.whereLayer('Domain');
    uiGate.mayOnlyAccessLayers(['Domain']);
    domainGate.mayOnlyBeAccessedByLayers(['Other']);

    final report = builder.asRule().check(project);
    expect(report.checkedCount, 3);
    expect(report.findings.single.message, 'Profile in layer UI may not access Domain via ../domain/model.dart');
  });

  test('assigns overlapping paths to the first declared matching layer', () {
    final report = Heimdall.layers()
        .layer('UI')
        .definedBy(['ui/**'])
        .layer('Domain')
        .definedBy(['domain/**'])
        .layer('Fallback')
        .definedBy(['**'])
        .whereLayer('UI')
        .mayOnlyAccessLayers(['Domain'])
        .whereLayer('Fallback')
        .mayNotBeAccessedByAnyLayer()
        .asRule()
        .check(project);

    expect(report.checkedCount, 3);
    expect(report.findings, isEmpty);
  });

  test('redefining layer paths preserves the original matching order', () {
    final builder = Heimdall.layers()
        .layer('Domain')
        .definedBy(['unused/**'])
        .layer('Fallback')
        .definedBy(['domain/**'])
        .layer('UI')
        .definedBy(['ui/**'])
        .whereLayer('UI')
        .mayOnlyAccessLayers(['Fallback']);
    final rule = builder.asRule();
    expect(rule.check(project).findings, isEmpty);

    builder.layer('Domain').definedBy(['domain/**']);

    final report = rule.check(project);
    expect(report.checkedCount, 3);
    expect(report.findings.single.message, contains('Profile in layer UI may not access Domain'));
  });

  test('existing rules observe layers and constraints added to their builder', () {
    final builder = Heimdall.layers().layer('UI').definedBy(['ui/**']).consideringOnlyDependenciesInLayers();
    final rule = builder.asRule();
    expect(rule.check(project).checkedCount, 1);
    expect(rule.check(project).findings, isEmpty);

    builder.layer('Domain').definedBy(['domain/**']);
    builder.whereLayer('UI').mayNotAccessAnyLayer();

    final report = rule.check(project);
    expect(report.checkedCount, 3);
    expect(report.findings.single.message, contains('Profile in layer UI may not access Domain'));
  });

  test('existing rules observe dependency scope switches in both directions', () {
    final builder = Heimdall.layers().layer('UI').definedBy(['ui/**']);
    final rule = builder.asRule();
    expect(rule.check(project).findings.single.message, contains('accesses undeclared layer'));

    builder.consideringOnlyDependenciesInLayers();
    expect(rule.check(project).findings, isEmpty);

    builder.consideringAllDependencies();
    expect(rule.check(project).findings.single.message, contains('accesses undeclared layer'));
  });
}
