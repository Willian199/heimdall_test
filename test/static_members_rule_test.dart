import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/class_fixtures/static_members');

  for (final scenario in [
    (name: 'Empty', onlyStatic: false),
    (name: 'ConstructorOnly', onlyStatic: false),
    (name: 'StaticOnly', onlyStatic: true),
    (name: 'Mixed', onlyStatic: false),
  ]) {
    test('static member conditions agree for ${scenario.name}', () {
      final positive = Heimdall.classes().that().haveTypeName(scenario.name).should().haveOnlyStaticMembers().check(project);
      final negative = Heimdall.classes().that().haveTypeName(scenario.name).should().notHaveOnlyStaticMembers().check(project);

      expect(positive.hasFindings, !scenario.onlyStatic);
      expect(negative.hasFindings, scenario.onlyStatic);
    });
  }

  test('static member predicates exclude constructors and accept accessors', () {
    final positive = Heimdall.classes().that().haveOnlyStaticMembers().should().haveTypeName('StaticOnly').check(project);
    final negative = Heimdall.classes().that().notHaveOnlyStaticMembers().should().not().haveTypeName('StaticOnly').check(project);

    positive.assertNoFindings();
    negative.assertNoFindings();

    expect(positive.checkedCount, 1);
    expect(negative.checkedCount, 3);
  });

  test('mixed classes report every instance member in source order', () {
    final report = Heimdall.classes().that().haveTypeName('Mixed').should().haveOnlyStaticMembers().check(project);

    expect(report.findings.map((finding) => finding.message), [
      'Mixed.first is not static',
      'Mixed.second is not static',
      'Mixed.total is not static',
      'Mixed.invoke is not static',
    ]);
  });
}
