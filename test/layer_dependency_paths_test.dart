import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

const _root = 'test/architecture_fixtures/layer_dependency_paths';

void main() {
  late String fixture;

  HeimdallProject importProject({List<ImportOption>? options, String root = 'lib'}) => HeimdallFileImporter(
    useCache: false,
    importOptions: options ?? const [ExcludeGeneratedDartImportOption.defaults()],
    referenceOptions: const ReferenceImportOptions.none(),
  ).importPath('$fixture/$root');

  HeimdallLayers domain() => Heimdall.layers().layer('Domain').definedBy(['domain/**']);

  HeimdallLayers generated({bool optional = false}) {
    final builder = domain();
    final definition = builder.layer('Generated');
    if (optional) {
      definition.allowEmpty();
    }
    return definition.definedByDependencyPaths(['generated/**']).consideringAllDependencies();
  }

  setUp(() {
    fixture = '$_root/base';
  });

  test('checks excluded targets without parsing or mutating the imported snapshot', () {
    fixture = '$_root/excluded';
    final project = importProject();
    final files = project.files.toList();
    final declarations = project.declarations.toList();
    expect(project.parseErrors, isEmpty);
    expect(project.fileByRelativePath('generated/localizations.g.dart'), isNull);

    final report = generated().whereLayer('Generated').mayNotBeAccessedByAnyLayer().asRule().check(project);
    expect(report.checkedCount, 1);
    final finding = report.findings.single;
    expect(finding.message, 'Layer Domain may not access Generated via ../generated/localizations.g.dart (import path fallback)');
    expect(finding.filePath, files.single.absolutePath);
    expect(finding.line, 1);
    expect(project.files, orderedEquals(files));
    expect(project.declarations, orderedEquals(declarations));
    expect(Heimdall.files().should().haveName('user.dart').check(project).checkedCount, 1);
  });

  test('an unused import of a nonexistent target fills a fallback layer', () {
    final report = generated().whereLayer('Generated').mayOnlyBeAccessedByLayers(['Domain']).asRule().check(importProject())..assertNoFindings();
    expect(report.checkedCount, 1);
  });

  test('custom importer exclusions use the same fallback without generated suffixes', () {
    fixture = '$_root/custom_exclusion';
    final project = importProject(options: [PathPredicateImportOption((path) => !PathMatcher.pathMatches(path, '**/hidden/**'))]);
    final files = project.files.toList();
    expect(project.fileByRelativePath('hidden/model.dart'), isNull);
    final report = domain()
        .layer('Hidden')
        .definedByDependencyPaths(['hidden/**'])
        .whereLayer('Hidden')
        .mayNotBeAccessedByAnyLayer()
        .consideringAllDependencies()
        .asRule()
        .check(project);
    expect(report.findings.single.message, 'Layer Domain may not access Hidden via ../hidden/model.dart (import path fallback)');
    expect(project.files, orderedEquals(files));
  });

  test('outgoing and incoming constraints accumulate without duplicate findings', () {
    final report = generated()
        .whereLayer('Domain')
        .mayNotAccessAnyLayer()
        .whereLayer('Generated')
        .mayOnlyBeAccessedByLayers(['Domain'])
        .whereLayer('Generated')
        .mayNotBeAccessedByAnyLayer()
        .asRule()
        .check(importProject());
    expect(report.findings, hasLength(1));
    expect(report.findings.single.message, contains('may not access Generated'));
  });

  test('an outgoing allowlist can explicitly allow fallback targets', () {
    generated().whereLayer('Domain').mayOnlyAccessLayers(['Generated']).asRule().check(importProject()).assertNoFindings();
  });

  test('mutating an outgoing list cannot silently permit a forbidden fallback dependency', () {
    final allowedTargets = <String>[];
    final project = importProject();
    final rule = generated().whereLayer('Domain').mayOnlyAccessLayers(allowedTargets).asRule();
    expect(rule.check(project).findings.single.message, contains('may not access Generated'));
    allowedTargets.add('Generated');
    expect(rule.check(project).findings.single.message, contains('may not access Generated'));
  });

  test('mutating incoming sources cannot alter a registered fallback restriction', () {
    final allowedSources = ['Domain'];
    final project = importProject();
    final rule = generated().whereLayer('Generated').mayOnlyBeAccessedByLayers(allowedSources).asRule();
    rule.check(project).assertNoFindings();
    allowedSources
      ..clear()
      ..add('Generated');
    rule.check(project).assertNoFindings();
  });

  test('mutating an incoming list cannot erase an invalid fallback source configuration', () {
    final allowedSources = ['Generated'];
    final project = importProject();
    final rule = generated().whereLayer('Generated').mayOnlyBeAccessedByLayers(allowedSources).asRule();
    expect(() => rule.check(project), throwsStateError);
    allowedSources
      ..clear()
      ..add('Domain');
    expect(() => rule.check(project), throwsStateError);
  });

  test('only-access-itself rejects fallback targets in other layers', () {
    final report = generated().whereLayer('Domain').mayOnlyAccessItself().asRule().check(importProject());
    expect(report.findings.single.message, contains('may not access Generated'));
  });

  test('imports-only sources are checked once without declarations', () {
    fixture = '$_root/imports_only';
    final project = importProject();
    expect(project.declarations, isEmpty);
    final report = generated().whereLayer('Generated').mayNotBeAccessedByAnyLayer().asRule().check(project);
    expect(report.findings.single.message, contains('(import path fallback)'));
  });

  test('already imported unused targets never enter fallback layers', () {
    fixture = '$_root/imported_unused';
    final project = importProject(options: []);
    generated(optional: true).whereLayer('Generated').mayNotBeAccessedByAnyLayer().asRule().check(project).assertNoFindings();
    expect(project.files, hasLength(2));
    final required = generated().asRule().check(project);
    expect(required.findings.single.message, contains('matched no eligible fallback dependencies'));
  });

  test('imported referenced targets use conventional layers despite overlapping fallback patterns', () {
    fixture = '$_root/imported_used';
    final project = importProject(options: []);
    final report = generated(
      optional: true,
    ).layer('Actual').definedBy(['generated/**']).whereLayer('Domain').mayNotAccessAnyLayer().asRule().check(project);
    expect(report.findings.single.message, 'User in layer Domain may not access Actual via ../generated/localizations.g.dart');
  });

  test('imported targets without conventional layers retain undeclared-layer findings', () {
    fixture = '$_root/imported_used';
    final report = generated(optional: true).asRule().check(importProject(options: []));
    expect(report.findings.single.message, 'User in layer Domain accesses undeclared layer via ../generated/localizations.g.dart');
  });

  test('default and imported-only scopes ignore excluded paths and layers-only ignores unmatched paths', () {
    final project = importProject();
    final builder = domain();
    final rule = builder.asRule();
    rule.check(project).assertNoFindings();
    builder.consideringAllDependencies();
    expect(rule.check(project).findings.single.message, contains('accesses undeclared layer'));
    builder.consideringOnlyImportedDependencies();
    rule.check(project).assertNoFindings();
    builder.consideringOnlyDependenciesInLayers();
    rule.check(project).assertNoFindings();
    builder.consideringAllDependencies();
    expect(rule.check(project).findings.single.message, contains('(import path fallback)'));
  });

  for (final target in ['excluded', 'base']) {
    test('layers-only scope checks $target targets without changing the imported snapshot', () {
      fixture = '$_root/$target';
      final project = importProject();
      final files = project.files.toList();
      final declarations = project.declarations.toList();
      final report = generated().whereLayer('Domain').mayNotAccessAnyLayer().consideringOnlyDependenciesInLayers().asRule().check(project);
      final finding = report.findings.single;
      expect(finding.message, 'Layer Domain may not access Generated via ../generated/localizations.g.dart (import path fallback)');
      expect(finding.filePath, files.single.absolutePath);
      expect(finding.line, 1);
      expect(report.checkedCount, 1);
      expect(project.files, orderedEquals(files));
      expect(project.declarations, orderedEquals(declarations));
    });
  }

  test('layers-only scope ignores undeclared imported and fallback targets without catch-all layers', () {
    fixture = '$_root/declared_layers';
    final project = importProject();
    final builder = Heimdall.layers()
        .layer('Services')
        .definedBy(['services/**'])
        .layer('Wire')
        .definedByDependencyPaths(['wire/**'])
        .whereLayer('Services')
        .mayOnlyAccessItself()
        .consideringOnlyDependenciesInLayers();
    final rule = builder.asRule();
    const wireFinding = 'Layer Services may not access Wire via package:scoped_layers_fixture/wire/invoice_payload.gen.dart (import path fallback)';
    final finding = rule.check(project).findings.single;
    expect(finding.message, wireFinding);
    expect(finding.filePath, project.fileByRelativePath('services/invoice_service.dart')!.absolutePath);
    expect(finding.line, 1);

    builder.consideringAllDependencies();
    expect(
      rule.check(project).findings.map((finding) => finding.message),
      unorderedEquals([
        wireFinding,
        'InvoiceService in layer Services accesses undeclared layer via ../support/sequence.dart',
        'Layer Services accesses undeclared layer via ../diagnostics/trace.g.dart (import path fallback)',
      ]),
    );
    builder.consideringOnlyDependenciesInLayers();
    expect(rule.check(project).findings.single.message, wireFinding);
  });

  test('layers-only scope fills required fallback layers with permitted dependencies', () {
    fixture = '$_root/declared_layers';
    Heimdall.layers()
        .layer('Services')
        .definedBy(['services/**'])
        .consideringOnlyDependenciesInLayers()
        .layer('Wire')
        .definedByDependencyPaths(['wire/**'])
        .whereLayer('Services')
        .mayOnlyAccessLayers(['Wire'])
        .whereLayer('Wire')
        .mayOnlyBeAccessedByLayers(['Services'])
        .asRule()
        .check(importProject())
        .assertNoFindings();
  });

  test('layers-only scope does not fill fallback layers with unmatched dependencies', () {
    final report = domain()
        .layer('Other')
        .definedByDependencyPaths(['other/**'])
        .consideringOnlyDependenciesInLayers()
        .asRule()
        .check(importProject());
    expect(report.findings.single.message, contains('Dependency layer "Other" matched no eligible fallback dependencies'));
  });

  test('layers-only scope never classifies imported targets with fallback patterns', () {
    fixture = '$_root/imported_used';
    final project = importProject(options: []);
    final builder = generated(optional: true).whereLayer('Domain').mayOnlyAccessItself().consideringOnlyDependenciesInLayers();
    final rule = builder.asRule();
    rule.check(project).assertNoFindings();
    builder.layer('Actual').definedBy(['generated/**']);
    expect(rule.check(project).findings.single.message, 'User in layer Domain may not access Actual via ../generated/localizations.g.dart');
  });

  test('unknown local targets inside the root fail without fallback definitions or constraints', () {
    final project = importProject();
    final report = domain().consideringAllDependencies().asRule().check(project);
    expect(report.findings.single.message, 'Layer Domain accesses undeclared layer via ../generated/localizations.g.dart (import path fallback)');
  });

  test('conventional patterns do not classify absent targets', () {
    final report = domain()
        .layer('Conventional')
        .allowEmpty()
        .definedBy(['generated/**'])
        .consideringAllDependencies()
        .asRule()
        .check(importProject());
    expect(report.findings.single.message, contains('accesses undeclared layer'));
  });

  test('outside-root targets and invalid and external URIs are ignored', () {
    fixture = '$_root/outside';
    domain()
        .layer('Everything')
        .allowEmpty()
        .definedByDependencyPaths(['**'])
        .whereLayer('Everything')
        .mayNotBeAccessedByAnyLayer()
        .consideringAllDependencies()
        .asRule()
        .check(importProject())
        .assertNoFindings();
  });

  test('custom import roots bound fallback paths even inside the same package', () {
    final project = importProject(root: 'lib/domain');
    Heimdall.layers().layer('Domain').definedBy(['**']).consideringAllDependencies().asRule().check(project).assertNoFindings();
  });

  test('malformed UTF-8 import paths stay unresolved without hiding valid fallback imports', () {
    fixture = '$_root/invalid_utf8';
    final project = importProject();
    final report = generated().whereLayer('Generated').mayNotBeAccessedByAnyLayer().asRule().check(project);
    expect(report.findings.single.message, 'Layer Domain may not access Generated via ../generated/valid.g.dart (import path fallback)');
    expect(report.findings.single.line, 6);
    final source = project.fileByRelativePath('domain/user.dart')!;
    for (final directive in source.importDirectives.take(5)) {
      expect(project.resolveDirective(directive).targetPath, isNull);
    }
  });

  test('invalid Windows paths do not abort or hide valid fallback imports', () {
    fixture = '$_root/invalid_windows';
    final project = importProject();
    final report = generated().whereLayer('Generated').mayNotBeAccessedByAnyLayer().asRule().check(project);
    expect(report.findings.single.message, 'Layer Domain may not access Generated via ../generated/valid.g.dart (import path fallback)');
    expect(report.findings.single.line, 8);
    final source = project.fileByRelativePath('domain/user.dart')!;
    expect(project.resolveDirective(source.importDirectives.first).targetPath, isNull);
    expect(project.resolveDirective(source.importDirectives[6]).targetPath, isNull);
  }, testOn: 'windows');

  test('encoded filenames valid on Unix remain eligible fallback targets', () {
    fixture = '$_root/invalid_windows';
    final report = generated().whereLayer('Generated').mayNotBeAccessedByAnyLayer().asRule().check(importProject());
    expect(report.findings, hasLength(8));
    expect(report.findings.every((finding) => finding.message.contains('may not access Generated')), isTrue);
    expect(report.findings.map((finding) => finding.line), orderedEquals([1, 2, 3, 4, 5, 6, 7, 8]));
  }, testOn: '!windows');

  test('relative and own-package imports preserve their URI and decoded path', () {
    fixture = '$_root/encoded';
    final report = domain()
        .layer('Generated')
        .definedByDependencyPaths(['generated/target space.g.dart'])
        .whereLayer('Generated')
        .mayNotBeAccessedByAnyLayer()
        .consideringAllDependencies()
        .asRule()
        .check(importProject());
    expect(report.findings, hasLength(2));
    expect(report.findings.map((finding) => finding.line), [1, 2]);
    expect(report.findings.first.message, contains('../generated/target%20space.g.dart'));
    expect(report.findings.last.message, contains('package:layer_paths_fixture/generated/target%20space.g.dart'));
  });

  test('nested packages resolve their own package imports from their own root', () {
    fixture = '$_root/nested';
    final report = Heimdall.layers()
        .layer('Domain')
        .definedBy(['nested/lib/domain/**'])
        .layer('Generated')
        .definedByDependencyPaths(['nested/lib/generated/**'])
        .whereLayer('Generated')
        .mayNotBeAccessedByAnyLayer()
        .consideringAllDependencies()
        .asRule()
        .check(importProject());
    expect(report.findings.single.message, contains('may not access Generated via package:nested_fixture/generated/nested.g.dart'));
  });

  test('conditional branches preserve URI-path associations with mixed imported targets', () {
    fixture = '$_root/conditional';
    final report = generated().whereLayer('Generated').mayNotBeAccessedByAnyLayer().asRule().check(importProject());
    expect(report.findings, hasLength(2));
    expect(report.findings.first.message, contains('../generated/io.g.dart'));
    expect(report.findings.last.message, contains('../generated/web.g.dart'));
    expect(report.findings.map((finding) => finding.line), [1, 1]);
  });

  test('duplicate conditional branches do not duplicate findings', () {
    fixture = '$_root/duplicate';
    expect(generated().whereLayer('Generated').mayNotBeAccessedByAnyLayer().asRule().check(importProject()).findings, hasLength(1));
  });

  test('exports and part directives do not activate the fallback', () {
    fixture = '$_root/non_imports';
    generated(optional: true).whereLayer('Generated').mayNotBeAccessedByAnyLayer().asRule().check(importProject()).assertNoFindings();
  });

  test('origins outside conventional layers do not activate the fallback', () {
    fixture = '$_root/unassigned';
    generated(optional: true).whereLayer('Generated').mayNotBeAccessedByAnyLayer().asRule().check(importProject()).assertNoFindings();
  });

  test('required fallback layers need eligible dependencies, not files on disk', () {
    fixture = '$_root/unreferenced_generated';
    final project = importProject();
    final report = generated().asRule().allowEmpty().check(project);
    expect(report.findings.single.message, contains('Dependency layer "Generated" matched no eligible fallback dependencies'));
    generated(optional: true).asRule().check(project).assertNoFindings();
  });

  test('fallback precedence follows registration order and fills only the winning layer', () {
    final builder = domain();
    final deferred = builder.layer('Later');
    builder.layer('First').definedByDependencyPaths(['**/*.g.dart']);
    deferred.definedByDependencyPaths(['generated/**']);
    builder.consideringAllDependencies();
    final report = builder.asRule().check(importProject());
    expect(report.findings.single.message, contains('Dependency layer "Later" matched no eligible fallback dependencies'));
  });

  test('allowEmpty does not suppress unknown-target findings or fill unrelated layers', () {
    final builder = domain().layer('Other').allowEmpty().definedByDependencyPaths(['other/**']).consideringAllDependencies();
    expect(builder.asRule().check(importProject()).findings.single.message, contains('accesses undeclared layer'));
  });

  test('scope validation happens at check time and observes later scope changes', () {
    final project = importProject();
    final builder = domain().layer('Generated').allowEmpty().definedByDependencyPaths(['generated/**']);
    final rule = builder.asRule().allowEmpty();
    expect(() => rule.check(project), throwsA(isA<StateError>().having((error) => error.message, 'message', contains('consideringAllDependencies'))));
    builder.consideringAllDependencies();
    rule.check(project).assertNoFindings();
    builder.consideringOnlyDependenciesInLayers();
    rule.check(project).assertNoFindings();
    builder.consideringOnlyImportedDependencies();
    expect(() => rule.check(project), throwsStateError);
    builder.consideringAllDependencies();
    rule.check(project).assertNoFindings();
  });

  final invalidRestrictions = <String, void Function(HeimdallLayers)>{
    'outgoing allowlist': (builder) {
      builder.whereLayer('Generated').mayOnlyAccessLayers(['Domain']);
    },
    'outgoing deny all': (builder) {
      builder.whereLayer('Generated').mayNotAccessAnyLayer();
    },
    'outgoing only itself': (builder) {
      builder.whereLayer('Generated').mayOnlyAccessItself();
    },
    'outgoing not itself': (builder) {
      builder.whereLayer('Generated').mayNotAccessItself();
    },
    'incoming only itself': (builder) {
      builder.whereLayer('Generated').mayOnlyBeAccessedByItself();
    },
    'incoming not itself': (builder) {
      builder.whereLayer('Generated').mayNotBeAccessedByItself();
    },
    'incoming list on ordinary layer': (builder) {
      builder.whereLayer('Domain').mayOnlyBeAccessedByLayers(['Generated']);
    },
    'incoming list on fallback layer': (builder) {
      builder.whereLayer('Generated').mayOnlyBeAccessedByLayers(['Generated']);
    },
  };
  for (final entry in invalidRestrictions.entries) {
    for (final layersOnly in [false, true]) {
      test('rejects fallback sources: ${entry.key} (layersOnly=$layersOnly)', () {
        fixture = '$_root/no_imports';
        final project = importProject();
        final builder = generated(optional: true);
        if (layersOnly) {
          builder.consideringOnlyDependenciesInLayers();
        }
        final rule = builder.asRule();
        rule.check(project).assertNoFindings();
        entry.value(builder);
        expect(
          () => rule.check(project),
          throwsA(isA<StateError>().having((error) => error.message, 'message', contains('cannot be used as a dependency source'))),
        );
      });
    }
  }

  test('definitions added after building a rule update classification and constraints', () {
    final project = importProject();
    final builder = domain().consideringAllDependencies();
    final rule = builder.asRule();
    expect(rule.check(project).findings.single.message, contains('undeclared layer'));
    builder.layer('Generated').definedByDependencyPaths(['generated/**']);
    rule.check(project).assertNoFindings();
    builder.whereLayer('Generated').mayNotBeAccessedByAnyLayer();
    expect(rule.check(project).findings.single.message, contains('may not access Generated'));
  });

  test('registration copies patterns and rejects duplicate names across definition kinds', () {
    final patterns = ['generated/**'];
    final builder = domain();
    final definition = builder.layer('Generated')..definedByDependencyPaths(patterns);
    builder.consideringAllDependencies();
    patterns.clear();
    expect(() => definition.definedBy(['**']), throwsArgumentError);
    expect(() => builder.layer('Generated').definedBy(['**']), throwsArgumentError);
    expect(() => builder.layer('Domain').definedByDependencyPaths(['**']), throwsArgumentError);
    builder.asRule().check(importProject()).assertNoFindings();
  });

  test('a rejected redefinition cannot make its registered fallback layer optional', () {
    fixture = '$_root/no_imports';
    final project = importProject();
    final builder = domain().consideringAllDependencies();
    final definition = builder.layer('Generated')..definedByDependencyPaths(['generated/**']);
    final rule = builder.asRule();
    expect(rule.check(project).findings.single.message, contains('matched no eligible fallback dependencies'));
    expect(() => definition.allowEmpty().definedByDependencyPaths(['other/**']), throwsArgumentError);
    expect(rule.check(project).findings.single.message, contains('matched no eligible fallback dependencies'));
  });

  test('one rule evaluates each imported snapshot independently', () {
    final first = importProject();
    fixture = '$_root/no_imports';
    final second = importProject();
    final rule = generated().asRule();
    rule.check(first).assertNoFindings();
    expect(rule.check(second).findings.single.message, contains('matched no eligible fallback dependencies'));
    rule.check(first).assertNoFindings();
  });
}
