import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  late HeimdallProject project;

  setUpAll(() {
    project = const HeimdallFileImporter(useCache: false).importPath(
      'test/architecture_fixtures/layer_self_access/lib',
    );
    expect(project.parseErrors, isEmpty);
    expect(project.declarations, hasLength(6));
  });

  HeimdallLayers layers() => Heimdall.layers()
      .layer('Domain')
      .definedBy(['domain/**'])
      .layer('Application')
      .definedBy(['application/**'])
      .layer('Infrastructure')
      .definedBy(['data/**']);

  const internal = 'UserService in layer Application may not access Application via service_options.dart';
  const outgoing = 'UserService in layer Application may not access Domain via ../domain/user.dart';
  const incoming = 'UserRepository in layer Infrastructure may not access Application via ../application/user_service.dart';

  final selfScenarios = <({String name, void Function(HeimdallLayerGate) configure, List<String> expected})>[
    (name: 'mayOnlyAccessItself', configure: (gate) => gate.mayOnlyAccessItself(), expected: [outgoing]),
    (name: 'mayNotAccessItself', configure: (gate) => gate.mayNotAccessItself(), expected: [internal]),
    (name: 'mayOnlyBeAccessedByItself', configure: (gate) => gate.mayOnlyBeAccessedByItself(), expected: [incoming]),
    (name: 'mayNotBeAccessedByItself', configure: (gate) => gate.mayNotBeAccessedByItself(), expected: [internal]),
  ];
  final scenarios = <({String name, void Function(HeimdallLayerGate) configure, List<String> expected})>[
    ...selfScenarios,
    (name: 'mayNotAccessAnyLayer', configure: (gate) => gate.mayNotAccessAnyLayer(), expected: [internal, outgoing]),
    (name: 'mayNotBeAccessedByAnyLayer', configure: (gate) => gate.mayNotBeAccessedByAnyLayer(), expected: [internal, incoming]),
    (name: 'outgoing list excluding itself', configure: (gate) => gate.mayOnlyAccessLayers(['Domain']), expected: [internal]),
    (
      name: 'incoming list excluding itself',
      configure: (gate) => gate.mayOnlyBeAccessedByLayers(['Infrastructure']),
      expected: [internal],
    ),
    (
      name: 'outgoing list including itself',
      configure: (gate) => gate.mayOnlyAccessLayers(['Application', 'Domain']),
      expected: [],
    ),
    (
      name: 'incoming list including itself',
      configure: (gate) => gate.mayOnlyBeAccessedByLayers(['Application', 'Infrastructure']),
      expected: [],
    ),
  ];

  for (final scenario in scenarios) {
    test('${scenario.name} preserves the intended internal and external dependencies', () {
      final builder = layers();
      final gate = builder.whereLayer('Application');
      // A deferred gate must retain its layer when another gate is created.
      builder.whereLayer('Domain');
      scenario.configure(gate);

      final report = builder.asRule().check(project);
      expect(report.checkedCount, 6);
      expect(report.findings.map((finding) => finding.message), unorderedEquals(scenario.expected));
      for (final finding in report.findings) {
        final isIncoming = finding.message == incoming;
        expect(
          finding.filePath,
          project.fileByRelativePath(isIncoming ? 'data/user_repository.dart' : 'application/user_service.dart')!.absolutePath,
        );
        expect(finding.line, finding.message == outgoing || isIncoming ? 2 : 1);
      }
    });
  }

  test('README architecture permits internal dependencies in all three layers', () {
    final report = layers()
        .whereLayer('Domain')
        .mayOnlyAccessItself()
        .whereLayer('Application')
        .mayOnlyAccessLayers(['Application', 'Domain'])
        .whereLayer('Infrastructure')
        .mayOnlyAccessLayers(['Infrastructure', 'Application', 'Domain'])
        .asRule()
        .check(project);

    expect(report.checkedCount, 6);
    expect(report.findings, isEmpty);
  });

  test('incoming and outgoing prohibitions report an internal dependency once', () {
    final report = layers()
        .whereLayer('Application')
        .mayNotAccessItself()
        .whereLayer('Application')
        .mayNotBeAccessedByItself()
        .asRule()
        .check(project);

    expect(report.findings.single.message, internal);
  });

  for (final incomingDirection in [false, true]) {
    for (final prohibitionFirst in [false, true]) {
      test('self-only permission cannot override a prohibition (incoming=$incomingDirection, prohibitionFirst=$prohibitionFirst)', () {
        final builder = layers();
        final gate = builder.whereLayer('Application');
        void prohibit() {
          if (incomingDirection) {
            gate.mayNotBeAccessedByAnyLayer();
          } else {
            gate.mayNotAccessAnyLayer();
          }
        }

        void permit() {
          if (incomingDirection) {
            gate.mayOnlyBeAccessedByItself();
          } else {
            gate.mayOnlyAccessItself();
          }
        }

        if (prohibitionFirst) {
          prohibit();
          permit();
        } else {
          permit();
          prohibit();
        }

        expect(
          builder.asRule().check(project).findings.map((finding) => finding.message),
          unorderedEquals([internal, if (incomingDirection) incoming else outgoing]),
        );
      });
    }

    test('self prohibition combines with an explicit allowed list (incoming=$incomingDirection)', () {
      final builder = layers();
      final gate = builder.whereLayer('Application');
      if (incomingDirection) {
        gate
          ..mayOnlyBeAccessedByLayers(['Application'])
          ..mayNotBeAccessedByItself();
      } else {
        gate
          ..mayOnlyAccessLayers(['Application'])
          ..mayNotAccessItself();
      }

      expect(
        builder.asRule().check(project).findings.map((finding) => finding.message),
        unorderedEquals([internal, if (incomingDirection) incoming else outgoing]),
      );
    });

    test('self prohibition preserves access involving layers defined later (incoming=$incomingDirection)', () {
      final builder = Heimdall.layers().layer('Application').definedBy(['application/**']).layer('Domain').definedBy(['domain/**']);
      final gate = builder.whereLayer('Application');
      if (incomingDirection) {
        gate.mayNotBeAccessedByItself();
      } else {
        gate.mayNotAccessItself();
      }
      final rule = builder.asRule();
      builder.layer('Infrastructure').definedBy(['data/**']);

      expect(rule.check(project).checkedCount, 6);
      expect(rule.check(project).findings.single.message, internal);
    });
  }

  for (final scenario in selfScenarios) {
    test('${scenario.name} preserves the separate policy for undeclared targets', () {
      final builder = Heimdall.layers().layer('Application').definedBy(['application/**']);
      scenario.configure(builder.whereLayer('Application'));
      final rule = builder.asRule();
      final expectedInternal = scenario.expected.contains(internal);
      expect(rule.check(project).findings, hasLength(expectedInternal ? 2 : 1));
      expect(
        rule.check(project).findings.map((finding) => finding.message),
        contains('UserService in layer Application accesses undeclared layer via ../domain/user.dart'),
      );

      builder.consideringOnlyDependenciesInLayers();
      expect(
        rule.check(project).findings.map((finding) => finding.message),
        expectedInternal ? equals([internal]) : isEmpty,
      );
    });
  }
}
