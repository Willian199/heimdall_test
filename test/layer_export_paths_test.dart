import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/library/layers/layer_export_path.dart';
import 'package:test/test.dart';

const _fixtureRoot = 'test/architecture_fixtures/layer_dependency_paths/barrel_exports/cases';

HeimdallProject _import(String fixture, {List<ImportOption> options = const [ExcludeGeneratedDartImportOption.defaults()]}) => HeimdallFileImporter(
  useCache: false,
  importOptions: options,
  referenceOptions: const ReferenceImportOptions.none(),
).importPath('$_fixtureRoot/$fixture/lib');

HeimdallLayers _layers({required bool layersOnly, bool optional = true}) {
  final builder = Heimdall.layers().layer('Services').definedBy(['services/**']);
  final definition = builder.layer('Wire');
  if (optional) {
    definition.allowEmpty();
  }
  definition.definedByDependencyPaths(['wire/**']);
  return layersOnly ? builder.consideringOnlyDependenciesInLayers() : builder.consideringAllDependencies();
}

void main() {
  for (final layersOnly in [false, true]) {
    group('barrel fallback (layersOnly=$layersOnly)', () {
      test('follows parsed barrels to an excluded target without changing the snapshot', () {
        final project = const HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions.none()).importPath(
          'test/architecture_fixtures/layer_dependency_paths/barrel_exports/lib',
        );
        final files = project.files.toList();
        final declarations = project.declarations.toList();
        expect(files, hasLength(3));
        expect(project.parseErrors, isEmpty);
        expect(project.fileByRelativePath('wire/envelope.g.dart'), isNull);

        final report = _layers(layersOnly: layersOnly, optional: false).whereLayer('Services').mayNotAccessAnyLayer().asRule().check(project);
        final finding = report.findings.single;
        expect(
          finding.message,
          'Layer Services may not access Wire via ../api/transport.dart -> internal/envelope.dart -> ../../wire/envelope.g.dart (import path fallback)',
        );
        expect(finding.filePath, project.fileByRelativePath('services/delivery_plan.dart')!.absolutePath);
        expect(finding.line, 1);
        expect(report.checkedCount, 1);
        expect(project.files, orderedEquals(files));
        expect(project.declarations, orderedEquals(declarations));
      });

      test('uses an open export path as evidence even without a declaration or symbol use', () {
        final project = _import('imports_only');
        expect(project.declarations, isEmpty);
        final report = _layers(layersOnly: layersOnly).whereLayer('Wire').mayNotBeAccessedByAnyLayer().asRule().check(project);
        expect(
          report.findings.single.message,
          'Layer Services may not access Wire via ../api/barrel.dart -> ../wire/packet.g.dart (import path fallback)',
        );
        expect(report.findings.single.line, 1);
      });

      test('permitted barrel dependencies fill required fallback layers', () {
        _layers(layersOnly: layersOnly, optional: false)
            .whereLayer('Services')
            .mayOnlyAccessLayers(['Wire'])
            .whereLayer('Wire')
            .mayOnlyBeAccessedByLayers(['Services'])
            .asRule()
            .check(_import('open'))
            .assertNoFindings();
      });

      const filters = <({String fixture, bool visible})>[
        (fixture: 'intersecting_show', visible: true),
        (fixture: 'disjoint_show', visible: false),
        (fixture: 'export_hide', visible: false),
        (fixture: 'import_hide', visible: false),
        (fixture: 'inner_hide', visible: false),
        (fixture: 'outer_hide', visible: false),
        (fixture: 'remaining_name', visible: true),
        (fixture: 'open_hides', visible: true),
        (fixture: 'private_name', visible: false),
        (fixture: 'same_directive_hide', visible: false),
        (fixture: 'repeated_show', visible: false),
      ];
      for (final filter in filters) {
        test('combines import and transitive export filters: ${filter.fixture}', () {
          final project = _import(filter.fixture);
          final report = _layers(layersOnly: layersOnly).whereLayer('Wire').mayNotBeAccessedByAnyLayer().asRule().check(project);
          expect(report.findings, hasLength(filter.visible ? 1 : 0));
          if (filter.visible) {
            expect(report.findings.single.message, contains('../api/barrel.dart -> nested.dart -> ../wire/packet.g.dart'));
          }
        });
      }

      test('a mutable barrel variable shadows both exported namespace entries', () {
        final project = _import('local_shadow');
        _layers(layersOnly: layersOnly).whereLayer('Wire').mayNotBeAccessedByAnyLayer().asRule().check(project).assertNoFindings();
      });

      for (final scenario in [
        (fixture: 'local_getter', visible: true),
        (fixture: 'local_setter', visible: true),
        (fixture: 'local_final', visible: true),
        (fixture: 'local_type', visible: true),
        (fixture: 'local_late_initialized', visible: true),
        (fixture: 'local_late_uninitialized', visible: false),
        (fixture: 'transitive_accessor_shadow', visible: false),
      ]) {
        test('preserves separate read and write namespaces: ${scenario.fixture}', () {
          final project = _import(scenario.fixture);
          final report = _layers(
            layersOnly: layersOnly,
          ).layer('Api').definedBy(['api/**']).whereLayer('Wire').mayNotBeAccessedByAnyLayer().asRule().check(project);
          expect(report.findings, hasLength(scenario.visible ? 1 : 0));
          if (scenario.visible) {
            expect(
              report.findings.single.message,
              'Layer Services may not access Wire via ../api/barrel.dart -> ../wire/state.g.dart (import path fallback)',
            );
            expect(report.findings.single.line, 1);
          }
        });
      }

      for (final fixture in ['shared_finite_visibility', 'shared_open_visibility', 'shared_mixed_visibility']) {
        test('propagates fresh names across shared barrels: $fixture', () {
          final project = _import(fixture);
          final report = _layers(layersOnly: layersOnly).whereLayer('Wire').mayNotBeAccessedByAnyLayer().asRule().check(project);
          expect(report.findings.single.message, contains('../api/barrel.dart -> right.dart -> shared.dart -> ../wire/state.g.dart'));
        });
      }

      test('a hidden branch cannot suppress another visible export route', () {
        final project = _import('alternative_route');
        final finding = _layers(layersOnly: layersOnly).whereLayer('Wire').mayNotBeAccessedByAnyLayer().asRule().check(project).findings.single;
        expect(finding.message, contains('../api/barrel.dart -> visible.dart -> ../wire/packet.g.dart'));
      });

      test('cycles terminate and diamond routes report each missing target once', () {
        final project = _import('cycle_diamond');
        final report = _layers(
          layersOnly: layersOnly,
        ).whereLayer('Services').mayNotAccessAnyLayer().whereLayer('Wire').mayNotBeAccessedByAnyLayer().asRule().check(project);
        expect(report.findings.single.message, contains('../api/barrel.dart -> left.dart -> ../wire/packet.g.dart'));
      });

      test('conditional exports preserve distinct target branches and ignore filtered branches', () {
        final project = _import('conditional_exports');
        final report = _layers(layersOnly: layersOnly).whereLayer('Wire').mayNotBeAccessedByAnyLayer().asRule().check(project);
        expect(
          report.findings.map((finding) => finding.message),
          unorderedEquals([
            'Layer Services may not access Wire via ../api/barrel.dart -> native.dart -> ../wire/native.g.dart (import path fallback)',
            'Layer Services may not access Wire via ../api/barrel.dart -> web.dart -> ../wire/web.g.dart (import path fallback)',
          ]),
        );
      });

      test('conditional imports inspect each imported barrel independently', () {
        final project = _import('conditional_imports');
        final report = _layers(layersOnly: layersOnly).whereLayer('Wire').mayNotBeAccessedByAnyLayer().asRule().check(project);
        expect(report.findings, hasLength(2));
        expect(report.findings.first.message, contains('../api/barrel.dart -> ../wire/packet.g.dart'));
        expect(report.findings.last.message, contains('../api/web.dart -> ../wire/web.g.dart'));
      });

      test('an imported export branch cannot suppress a missing alternative', () {
        final project = _import('imported_branch');
        final report = _layers(layersOnly: layersOnly).whereLayer('Wire').mayNotBeAccessedByAnyLayer().asRule().check(project);
        expect(report.findings.single.message, contains('../api/barrel.dart -> ../wire/web.g.dart'));
      });

      test('reused barrel paths preserve each import filter and source line', () {
        final project = _import('reused_filters');
        final finding = _layers(layersOnly: layersOnly).whereLayer('Wire').mayNotBeAccessedByAnyLayer().asRule().check(project).findings.single;
        expect(finding.line, 2);
        expect(finding.message, contains('../api/barrel.dart -> ../wire/packet.g.dart'));
      });

      test('reused cyclic graphs retain paths from every import root', () {
        final project = _import('reused_cycles');
        final report = _layers(layersOnly: layersOnly).whereLayer('Wire').mayNotBeAccessedByAnyLayer().asRule().check(project);
        expect(report.findings.map((finding) => finding.line), [1, 2]);
        expect(report.findings.last.message, contains('../api/other.dart -> barrel.dart -> ../wire/packet.g.dart'));
      });

      test('distinct dependency layers behind one import retain their own constraints', () {
        final project = _import('multiple_layers');
        final builder = _layers(
          layersOnly: layersOnly,
        ).layer('Storage').definedByDependencyPaths(['storage/**']).whereLayer('Services').mayOnlyAccessLayers(['Wire']);
        final report = builder.asRule().check(project);
        expect(report.findings.single.message, contains('may not access Storage via ../api/barrel.dart -> ../storage/cache.gen.dart'));
      });

      test('barrel fallback never starts from files outside conventional source layers', () {
        final project = _import('unassigned');
        final builder = Heimdall.layers()
            .layer('Support')
            .allowEmpty()
            .definedBy(['services/**'])
            .layer('Wire')
            .allowEmpty()
            .definedByDependencyPaths(['wire/**'])
            .whereLayer('Wire')
            .mayNotBeAccessedByAnyLayer();
        if (layersOnly) {
          builder.consideringOnlyDependenciesInLayers();
        } else {
          builder.consideringAllDependencies();
        }
        builder.asRule().check(project).assertNoFindings();
      });

      test('relative and own-package export URIs resolve to the same target', () {
        final project = _import('package_uris');
        final report = _layers(layersOnly: layersOnly).whereLayer('Wire').mayNotBeAccessedByAnyLayer().asRule().check(project);
        expect(report.findings.single.message, contains('package:layer_exports_fixture/api/barrel.dart -> ../wire/packet.g.dart'));
      });

      test('imports and parts inside a barrel are not reexports', () {
        final project = _import('not_exports');
        _layers(layersOnly: layersOnly).whereLayer('Wire').mayNotBeAccessedByAnyLayer().asRule().check(project).assertNoFindings();
      });

      test('outside-root, SDK, external and malformed exports never enter fallback', () {
        final project = _import('invalid_exports');
        _layers(layersOnly: layersOnly).whereLayer('Wire').mayNotBeAccessedByAnyLayer().asRule().check(project).assertNoFindings();
      });

      test('already imported leaves keep actual-use analysis and conventional classification', () {
        final project = _import('imported_used', options: []);
        final report = _layers(
          layersOnly: layersOnly,
        ).layer('ImportedWire').definedBy(['wire/**']).whereLayer('Services').mayNotAccessAnyLayer().asRule().check(project);
        expect(report.findings.single.message, 'Processor in layer Services may not access ImportedWire via ../api/barrel.dart');
      });

      test('unused exports of imported leaves never trigger fallback', () {
        final project = _import('imported_unused', options: []);
        _layers(
          layersOnly: layersOnly,
        ).layer('ImportedWire').definedBy(['wire/**']).whereLayer('Services').mayNotAccessAnyLayer().asRule().check(project).assertNoFindings();
      });

      test('filtered paths do not fill required fallback layers', () {
        final project = _import('filtered');
        final report = _layers(layersOnly: layersOnly, optional: false).asRule().check(project);
        expect(report.findings.single.message, contains('Dependency layer "Wire" matched no eligible fallback dependencies'));
      });
    });
  }

  test('imported-only and default scopes do not follow missing export targets', () {
    final project = _import('open');
    final builder = Heimdall.layers().layer('Services').definedBy(['services/**']).whereLayer('Services').mayNotAccessAnyLayer();
    final rule = builder.asRule();
    rule.check(project).assertNoFindings();
    builder.consideringOnlyImportedDependencies();
    rule.check(project).assertNoFindings();
  });

  test('undeclared export targets follow the current scope without cached layer assignments', () {
    final project = _import('open');
    final builder = Heimdall.layers().layer('Services').definedBy(['services/**']).consideringAllDependencies();
    final rule = builder.asRule();
    expect(
      rule.check(project).findings.single.message,
      'Layer Services accesses undeclared layer via ../api/barrel.dart -> ../wire/packet.g.dart (import path fallback)',
    );
    builder.consideringOnlyDependenciesInLayers();
    rule.check(project).assertNoFindings();
    builder.layer('Wire').definedByDependencyPaths(['wire/**']);
    builder.whereLayer('Wire').mayNotBeAccessedByAnyLayer();
    expect(rule.check(project).findings.single.message, contains('may not access Wire'));
    builder.consideringAllDependencies();
    expect(rule.check(project).findings.single.message, contains('may not access Wire'));
  });

  test('one rule evaluates export graphs independently for each project snapshot', () {
    final rule = _layers(layersOnly: true).whereLayer('Wire').mayNotBeAccessedByAnyLayer().asRule();
    expect(rule.check(_import('open')).findings, hasLength(1));
    rule.check(_import('empty_barrel')).assertNoFindings();
  });

  for (final layersOnly in [false, true]) {
    test('independent builders isolate fallback classifications and restrictions (layersOnly=$layersOnly)', () {
      final project = _import('open');
      final forbidden = _layers(layersOnly: layersOnly).whereLayer('Wire').mayNotBeAccessedByAnyLayer().asRule();
      final independent = Heimdall.layers().layer('Services').definedBy(['services/**']).layer('Payload').definedByDependencyPaths(['wire/**']);
      if (layersOnly) {
        independent.consideringOnlyDependenciesInLayers();
      } else {
        independent.consideringAllDependencies();
      }
      final permitted = independent.asRule();
      for (var i = 0; i < 3; i++) {
        expect(forbidden.check(project).findings.single.message, contains('may not access Wire'));
        permitted.check(project).assertNoFindings();
      }
      independent.whereLayer('Payload').mayNotBeAccessedByAnyLayer();
      expect(permitted.check(project).findings.single.message, contains('may not access Payload'));
      expect(forbidden.check(project).findings.single.message, contains('may not access Wire'));
    });
  }

  test('independent builders isolate target scopes on the same project', () {
    final project = _import('open');
    final broad = Heimdall.layers().layer('Services').definedBy(['services/**']).consideringAllDependencies();
    final declared = Heimdall.layers().layer('Services').definedBy(['services/**']).consideringOnlyDependenciesInLayers();
    final imported = Heimdall.layers().layer('Services').definedBy(['services/**']).consideringOnlyImportedDependencies();
    final broadRule = broad.asRule();
    final declaredRule = declared.asRule();
    final importedRule = imported.asRule();
    for (var i = 0; i < 3; i++) {
      expect(broadRule.check(project).findings.single.message, contains('accesses undeclared layer'));
      declaredRule.check(project).assertNoFindings();
      importedRule.check(project).assertNoFindings();
    }
    declared.layer('Wire').definedByDependencyPaths(['wire/**']);
    declared.whereLayer('Wire').mayNotBeAccessedByAnyLayer();
    expect(declaredRule.check(project).findings.single.message, contains('may not access Wire'));
    importedRule.check(project).assertNoFindings();
    expect(broadRule.check(project).findings.single.message, contains('accesses undeclared layer'));
  });

  test('independent builders classify imported declarations using their own layers', () {
    final project = _import('imported_used', options: []);
    final forbidden = Heimdall.layers()
        .layer('Services')
        .definedBy(['services/**'])
        .layer('ImportedWire')
        .definedBy(['wire/**'])
        .whereLayer('Services')
        .mayNotAccessAnyLayer()
        .asRule();
    final independent = Heimdall.layers().layer('Services').definedBy(['services/**']).layer('Transport').definedBy(['wire/**']);
    final permitted = independent.asRule();
    for (var i = 0; i < 3; i++) {
      expect(forbidden.check(project).findings.single.message, contains('may not access ImportedWire'));
      permitted.check(project).assertNoFindings();
    }
    independent.whereLayer('Services').mayNotAccessAnyLayer();
    expect(permitted.check(project).findings.single.message, contains('may not access Transport'));
    expect(forbidden.check(project).findings.single.message, contains('may not access ImportedWire'));
  });

  test('shared export diamonds expose one representative path per destination', () {
    final project = _import('shared_diamond');
    final source = project.fileByRelativePath('services/consumer.dart')!;
    final barrel = project.fileByRelativePath('api/entry.dart')!;
    final paths = LayerExportPathIndex(project).throughImport(barrel, source.importDirectives.single, '../api/entry.dart').toList();
    expect(project.files, hasLength(34));
    expect(paths, hasLength(1));
    expect(paths.single.targetUris, hasLength(18));
    expect(paths.single.targetUris.first, '../api/entry.dart');
    expect(paths.single.targetUris.last, '../wire/packet.g.dart');
    expect(_layers(layersOnly: true).whereLayer('Wire').mayNotBeAccessedByAnyLayer().asRule().check(project).findings, hasLength(1));
  });

  for (final scope in ['default', 'declared', 'imported', 'all']) {
    test('conventional rules resolve classes through barrels without fallback layers: $scope', () {
      final project = _import('imported_used', options: []);
      final builder = Heimdall.layers()
          .layer('Services')
          .definedBy(['services/**'])
          .layer('ImportedWire')
          .definedBy(['wire/**'])
          .whereLayer('Services')
          .mayNotAccessAnyLayer();
      switch (scope) {
        case 'declared':
          builder.consideringOnlyDependenciesInLayers();
        case 'imported':
          builder.consideringOnlyImportedDependencies();
        case 'all':
          builder.consideringAllDependencies();
      }
      expect(
        builder.asRule().check(project).findings.single.message,
        'Processor in layer Services may not access ImportedWire via ../api/barrel.dart',
      );
    });
  }
}
