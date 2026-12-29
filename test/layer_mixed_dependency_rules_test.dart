import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

const _root = 'test/architecture_fixtures/layer_dependency_paths/mixed_rules/lib';
const _internal = 'Service in layer Application may not access Application via options.dart';
const _outgoing = 'Service in layer Application may not access Domain via ../domain/user.dart';
const _incoming = 'Repository in layer Infrastructure may not access Application via ../application/service.dart';
const _applicationFallback = 'Layer Application may not access Generated via ../generated/generated.g.dart (import path fallback)';
const _infrastructureFallback = 'Layer Infrastructure may not access Generated via ../generated/generated.g.dart (import path fallback)';

HeimdallLayers _layers() => Heimdall.layers()
    .layer('Domain')
    .definedBy(['domain/**'])
    .layer('Application')
    .definedBy(['application/**'])
    .layer('Infrastructure')
    .definedBy(['data/**'])
    .layer('Generated')
    .definedByDependencyPaths(['generated/**'])
    .consideringAllDependencies();

void main() {
  late HeimdallProject project;
  setUpAll(() {
    project = const HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions.none()).importPath(_root);
    expect(project.parseErrors, isEmpty);
    expect(project.fileByRelativePath('generated/generated.g.dart'), isNull);
  });

  final cases = <({String name, List<void Function(HeimdallLayers)> restrictions, List<String> expected})>[
    (name: 'unrestricted layers permit all declared destinations', restrictions: [], expected: []),
    (
      name: 'incoming fallback allowlist distinguishes source layers',
      restrictions: [
        (builder) => builder.whereLayer('Generated').mayOnlyBeAccessedByLayers(['Application']),
      ],
      expected: [_infrastructureFallback],
    ),
    (
      name: 'incoming fallback prohibition checks both origins',
      restrictions: [(builder) => builder.whereLayer('Generated').mayNotBeAccessedByAnyLayer()],
      expected: [_applicationFallback, _infrastructureFallback],
    ),
    (
      name: 'outgoing allowlist can permit both imported and fallback destinations',
      restrictions: [
        (builder) => builder.whereLayer('Application').mayOnlyAccessLayers(['Application', 'Domain', 'Generated']),
      ],
      expected: [],
    ),
    (
      name: 'outgoing allowlist rejects only its omitted fallback destination',
      restrictions: [
        (builder) => builder.whereLayer('Application').mayOnlyAccessLayers(['Application', 'Domain']),
      ],
      expected: [_applicationFallback],
    ),
    (
      name: 'outgoing fallback-only allowlist rejects conventional destinations',
      restrictions: [
        (builder) => builder.whereLayer('Application').mayOnlyAccessLayers(['Generated']),
      ],
      expected: [_internal, _outgoing],
    ),
    (
      name: 'outgoing prohibition rejects conventional and fallback targets',
      restrictions: [(builder) => builder.whereLayer('Application').mayNotAccessAnyLayer()],
      expected: [_internal, _outgoing, _applicationFallback],
    ),
    (
      name: 'outgoing self-only rule rejects both kinds of external destination',
      restrictions: [(builder) => builder.whereLayer('Application').mayOnlyAccessItself()],
      expected: [_outgoing, _applicationFallback],
    ),
    (
      name: 'outgoing self prohibition leaves external destinations unchanged',
      restrictions: [(builder) => builder.whereLayer('Application').mayNotAccessItself()],
      expected: [_internal],
    ),
    (
      name: 'incoming conventional allowlist leaves outgoing fallback unchanged',
      restrictions: [
        (builder) => builder.whereLayer('Application').mayOnlyBeAccessedByLayers(['Application', 'Infrastructure']),
      ],
      expected: [],
    ),
    (
      name: 'incoming self-only rule restricts only the incoming direction',
      restrictions: [(builder) => builder.whereLayer('Application').mayOnlyBeAccessedByItself()],
      expected: [_incoming],
    ),
    (
      name: 'incoming self prohibition restricts only the internal dependency',
      restrictions: [(builder) => builder.whereLayer('Application').mayNotBeAccessedByItself()],
      expected: [_internal],
    ),
    (
      name: 'incoming prohibition does not reject outgoing fallback dependencies',
      restrictions: [(builder) => builder.whereLayer('Application').mayNotBeAccessedByAnyLayer()],
      expected: [_internal, _incoming],
    ),
    (
      name: 'destination permission cannot override an outgoing prohibition',
      restrictions: [
        (builder) => builder.whereLayer('Application').mayNotAccessAnyLayer(),
        (builder) => builder.whereLayer('Generated').mayOnlyBeAccessedByLayers(['Application', 'Infrastructure']),
      ],
      expected: [_internal, _outgoing, _applicationFallback],
    ),
    (
      name: 'source permission cannot override a destination prohibition',
      restrictions: [
        (builder) => builder.whereLayer('Application').mayOnlyAccessLayers(['Application', 'Domain', 'Generated']),
        (builder) => builder.whereLayer('Generated').mayNotBeAccessedByAnyLayer(),
      ],
      expected: [_applicationFallback, _infrastructureFallback],
    ),
    (
      name: 'incoming conventional prohibition preserves unrelated fallback edges',
      restrictions: [
        (builder) => builder.whereLayer('Application').mayOnlyAccessLayers(['Application', 'Domain', 'Generated']),
        (builder) => builder.whereLayer('Domain').mayOnlyBeAccessedByLayers(['Infrastructure']),
      ],
      expected: [_outgoing],
    ),
    (
      name: 'two restrictions on one fallback destination report each origin once',
      restrictions: [
        (builder) => builder.whereLayer('Generated').mayOnlyBeAccessedByLayers(['Application']),
        (builder) => builder.whereLayer('Generated').mayNotBeAccessedByAnyLayer(),
      ],
      expected: [_applicationFallback, _infrastructureFallback],
    ),
  ];

  for (final scenario in cases) {
    for (final layersOnly in [false, true]) {
      for (final reversed in [false, if (scenario.restrictions.length > 1) true]) {
        test('${scenario.name} (layersOnly=$layersOnly, reversed=$reversed)', () {
          final builder = _layers();
          if (layersOnly) {
            builder.consideringOnlyDependenciesInLayers();
          }
          final restrictions = reversed ? scenario.restrictions.reversed : scenario.restrictions;
          for (final configure in restrictions) {
            configure(builder);
          }
          final report = builder.asRule().check(project);
          expect(report.checkedCount, 1);
          expect(report.findings.map((finding) => finding.message), unorderedEquals(scenario.expected));
          for (final finding in report.findings) {
            final infrastructure = finding.message == _incoming || finding.message == _infrastructureFallback;
            expect(finding.filePath, project.fileByRelativePath(infrastructure ? 'data/repository.dart' : 'application/service.dart')!.absolutePath);
            final line = switch (finding.message) {
              _internal || _incoming => 1,
              _outgoing || _infrastructureFallback => 2,
              _applicationFallback => 3,
              _ => throw StateError('Unexpected dependency finding'),
            };
            expect(finding.line, line);
          }
        });
      }
    }
  }

  test('fallback definitions cannot capture conventional sources or imported targets', () {
    final report = Heimdall.layers()
        .layer('Generated')
        .definedByDependencyPaths(['**'])
        .layer('Domain')
        .definedBy(['domain/**'])
        .layer('Application')
        .definedBy(['application/**'])
        .layer('Infrastructure')
        .definedBy(['data/**'])
        .whereLayer('Generated')
        .mayOnlyBeAccessedByLayers(['Application'])
        .consideringAllDependencies()
        .asRule()
        .check(project);
    expect(report.findings.single.message, _infrastructureFallback);
  });

  test('a fallback source error is detected even when the constraint precedes its definition', () {
    final builder = Heimdall.layers().whereLayer('Application').mayOnlyBeAccessedByLayers(['Generated']);
    final rule = builder.asRule();
    builder.layer('Application').definedBy(['application/**']);
    builder.layer('Generated').allowEmpty().definedByDependencyPaths(['generated/**']);
    builder.consideringAllDependencies();
    expect(() => rule.check(project), throwsStateError);
  });

  test('scope switches preserve incoming restrictions and do not leak fallback findings', () {
    final builder = Heimdall.layers()
        .layer('Application')
        .definedBy(['application/**'])
        .layer('Infrastructure')
        .definedBy(['data/**'])
        .whereLayer('Application')
        .mayOnlyBeAccessedByItself();
    final rule = builder.asRule();
    const domainOutsideLayers = 'Service in layer Application accesses undeclared layer via ../domain/user.dart';
    const appFallbackOutsideLayers = 'Layer Application accesses undeclared layer via ../generated/generated.g.dart (import path fallback)';
    const infraFallbackOutsideLayers = 'Layer Infrastructure accesses undeclared layer via ../generated/generated.g.dart (import path fallback)';
    expect(rule.check(project).findings.map((finding) => finding.message), unorderedEquals([domainOutsideLayers, _incoming]));

    builder.consideringOnlyDependenciesInLayers();
    expect(rule.check(project).findings.single.message, _incoming);

    builder.consideringAllDependencies();
    expect(
      rule.check(project).findings.map((finding) => finding.message),
      unorderedEquals([domainOutsideLayers, _incoming, appFallbackOutsideLayers, infraFallbackOutsideLayers]),
    );

    builder.consideringOnlyImportedDependencies();
    expect(rule.check(project).findings.map((finding) => finding.message), unorderedEquals([domainOutsideLayers, _incoming]));
  });

  test('projectFiles still checks fallback paths when every imported destination is allowed', () {
    final builder = Heimdall.layers()
        .layer('Domain')
        .definedBy(['domain/**'])
        .layer('Application')
        .definedBy(['application/**'])
        .layer('Infrastructure')
        .definedBy(['data/**'])
        .consideringAllDependencies();
    final rule = builder.asRule();
    const application = 'Layer Application accesses undeclared layer via ../generated/generated.g.dart (import path fallback)';
    const infrastructure = 'Layer Infrastructure accesses undeclared layer via ../generated/generated.g.dart (import path fallback)';
    expect(rule.check(project).findings.map((finding) => finding.message), unorderedEquals([application, infrastructure]));

    builder.layer('Generated').definedByDependencyPaths(['generated/**']);
    rule.check(project).assertNoFindings();
    builder.whereLayer('Generated').mayNotBeAccessedByAnyLayer();
    for (var check = 0; check < 2; check++) {
      expect(rule.check(project).findings.map((finding) => finding.message), unorderedEquals([_applicationFallback, _infrastructureFallback]));
    }
    expect(project.fileByRelativePath('generated/generated.g.dart'), isNull);
  });
}
