import 'dart:convert';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

import 'support/memory_freeze_store.dart';

void main() {
  group('freeze baselines', () {
    const fixture = 'test/importer_fixtures/freeze';
    const importer = HeimdallFileImporter(useCache: false);
    late MemoryFreezeStore baseline;

    setUp(() => baseline = MemoryFreezeStore());

    HeimdallProject project(String variant, [String root = 'lib']) => importer.importPath('$fixture/$variant/$root');
    HeimdallRule<HeimdallSourceFile> importsRule() => Heimdall.files().should().notImportUriMatching(RegExp(r'^dart:(mirrors|io)$'));
    Map<String, dynamic> saved() => jsonDecode(baseline.content!) as Map<String, dynamic>;
    List<dynamic> entries() => saved()['entries'] as List<dynamic>;

    test('line shifts stay frozen without rewriting the baseline', () {
      final frozen = importsRule().freeze(store: baseline);
      final original = project('original');
      expect(frozen.check(original).findings.single.filePath, original.files.single.absolutePath);
      expect(entries().single['filePath'], 'legacy.dart');
      final before = baseline.content;
      for (final variant in ['original', 'shifted', 'shifted_twice']) {
        final report = frozen.check(project(variant));
        expect(report.findings, isEmpty);
        expect(report.checkedCount, 1);
        report.assertNoFindings();
      }
      expect(baseline.content, before);
      expect(baseline.writes, 1);
      expect(saved()['version'], 1);
    });

    test('reads a committed JSON baseline without creating or updating files', () {
      final frozen = importsRule().freeze(
        storePath: 'test/importer_fixtures/freeze/baselines/original.json',
        createIfMissing: false,
        updateMode: FreezeUpdateMode.readOnly,
      );
      expect(frozen.check(project('original')).findings, isEmpty);
      expect(frozen.check(project('shifted')).findings, isEmpty);
      importsRule().freeze(store: baseline).check(project('original'));
      expect(saved(), jsonDecode(frozen.store.read()!));
    });

    for (final algorithm in FreezeAlgorithm.values) {
      final name = algorithm.name;
      test('$name survives relocation but treats a changed import root as a new finding', () {
        final frozen = importsRule().freeze(store: baseline, algorithm: algorithm, onMissingIdentity: FreezeIdentityFallback.fail);
        expect(frozen.check(project('original')).findings, hasLength(1));
        final before = baseline.content;
        expect(frozen.check(project('original', '')).findings, hasLength(1));
        expect(baseline.content, before);
        expect(frozen.check(project('original')).findings, isEmpty);
        expect(frozen.check(project('original', '')).findings, hasLength(1));
        expect(saved()['scope'], {
          'root': 'lib',
          'files': ['legacy.dart'],
        });
      });

      test('$name matches absolute relative and URI paths without storing the checkout root', () {
        var pathStyle = 'absolute';
        final rule = Heimdall.files().should().satisfy(
          HeimdallCondition(
            'custom',
            (file, _) => HeimdallFindings(
              subject: file,
              passed: false,
              findings: [
                HeimdallValidationInfo(
                  filePath: switch (pathStyle) {
                    'relative' => 'legacy.dart',
                    'backslashes' => r'.\legacy.dart',
                    'uri' => Uri.file(file.absolutePath).toString(),
                    _ => file.absolutePath,
                  },
                  line: 1,
                  column: 8,
                  message: 'custom',
                ),
              ],
            ),
          ),
        );
        final frozen = rule.freeze(store: baseline, algorithm: algorithm, onMissingIdentity: FreezeIdentityFallback.fail)..check(project('original'));
        final before = baseline.content;
        expect(entries().single['filePath'], 'legacy.dart');
        expect((jsonDecode(entries().single['key'] as String) as List)[2], 'legacy.dart');
        for (final style in ['relative', 'backslashes', 'uri']) {
          pathStyle = style;
          expect(frozen.check(project('original')).findings, isEmpty);
          expect(baseline.content, before);
        }
        expect(baseline.writes, 1);
      });
    }

    test('exact location reports a shifted finding on every run', () {
      final frozen = importsRule().freeze(store: baseline, algorithm: FreezeAlgorithm.exactLocation)..check(project('original'));
      expect(frozen.check(project('shifted')).findings, hasLength(1));
      expect(entries(), isEmpty);
      expect(frozen.check(project('shifted')).findings, hasLength(1));
    });

    test('ignore location consumes accepted occurrences individually', () {
      final frozen = importsRule().freeze(store: baseline, algorithm: FreezeAlgorithm.ignoreLocation)..check(project('original'));
      expect(frozen.check(project('extra_import')).findings, hasLength(1));
      expect(frozen.check(project('extra_import')).findings, hasLength(1));
      expect(entries().single['count'], 1);
      expect(frozen.check(project('io')).findings, isEmpty);
    });

    test('source line trims indentation but retains internal spacing', () {
      final frozen = importsRule().freeze(store: baseline, algorithm: FreezeAlgorithm.sourceLine)..check(project('original'));
      expect(frozen.check(project('indent')).findings, isEmpty);
      expect(frozen.check(project('spaces')).findings, hasLength(1));
    });

    test('tokens ignore formatting and comments but distinguish URI values', () {
      final frozen = importsRule().freeze(store: baseline)..check(project('original'));
      expect(frozen.check(project('multiline')).findings, isEmpty);
      expect(frozen.check(project('io')).findings, hasLength(1));
    });

    test('spaces inside literals are preserved', () {
      final frozen = Heimdall.files().should().notImportUriMatching(RegExp('^package:')).freeze(store: baseline)..check(project('import_space'));
      expect(frozen.check(project('import_joined')).findings, hasLength(1));
    });

    test('whitespace comparison can be enabled', () {
      final frozen = importsRule().freeze(store: baseline, ignoreWhitespace: false)..check(project('original'));
      expect(frozen.check(project('spaces')).findings, hasLength(1));
    });

    test('comment comparison can be enabled', () {
      final frozen = importsRule().freeze(store: baseline, ignoreComments: false)..check(project('original'));
      expect(frozen.check(project('comment')).findings, hasLength(1));
    });

    test('declaration token identities exclude unrelated bodies', () {
      final frozen = Heimdall.classes().should().beFinal().freeze(store: baseline)..check(project('class_before'));
      expect(frozen.check(project('class_after')).findings, isEmpty);
    });

    test('structural members survive header and body edits but detect renames', () {
      final frozen =
          Heimdall.methods()
              .should()
              .haveReturnType('String')
              .freeze(
                store: baseline,
                algorithm: FreezeAlgorithm.structural,
                onMissingIdentity: FreezeIdentityFallback.fail,
              )
            ..check(project('method_before'));
      expect(frozen.check(project('method_after')).findings, isEmpty);
      expect(frozen.check(project('method_renamed')).findings, hasLength(1));
    });

    test('token identities detect method signature changes', () {
      final frozen = Heimdall.methods().should().haveReturnType('String').freeze(store: baseline)..check(project('method_before'));
      expect(frozen.check(project('method_after')).findings, hasLength(1));
    });

    HeimdallRule<HeimdallMember> allMethodsFail() => Heimdall.methods().should().satisfy(
      HeimdallCondition('always fail', (member, _) => HeimdallFindings(subject: member, passed: false)),
    );

    test('structural identities distinguish owners with identical diagnostics', () {
      final frozen = allMethodsFail().freeze(store: baseline, algorithm: FreezeAlgorithm.structural);
      expect(frozen.check(project('owner_before')).findings, hasLength(1));
      expect(frozen.check(project('owner_reordered')).findings, isEmpty);
      expect(frozen.check(project('owner_changed')).findings, hasLength(1));
    });

    test('structural identities distinguish getters and setters', () {
      final frozen = allMethodsFail().freeze(store: baseline, algorithm: FreezeAlgorithm.structural)..check(project('accessors_before'));
      expect(entries(), hasLength(2));
      expect(frozen.check(project('accessors_after')).findings, isEmpty);
    });

    test('unnamed extensions retain separate identities', () {
      final frozen =
          Heimdall.classes()
              .should()
              .satisfy(
                HeimdallCondition('always fail', (declaration, _) => HeimdallFindings(subject: declaration, passed: false)),
              )
              .freeze(store: baseline, algorithm: FreezeAlgorithm.structural, onMissingIdentity: FreezeIdentityFallback.fail)
            ..check(project('extensions_before'));
      expect(entries(), hasLength(2));
      expect(frozen.check(project('extensions_after')).findings, isEmpty);
    });

    test('duplicate counts decrease only when an occurrence is fixed', () {
      final frozen = importsRule().freeze(store: baseline)..check(project('double'));
      expect(entries().single['count'], 2);
      expect(frozen.check(project('original')).findings, isEmpty);
      expect(entries().single['count'], 1);
      expect(frozen.check(project('double')).findings, hasLength(1));
      expect(frozen.check(project('double')).findings, hasLength(1));
    });

    test('resolved findings are removed and reintroduced findings stay new', () {
      final frozen = importsRule().freeze(store: baseline)..check(project('original'));
      expect(frozen.check(project('clean')).findings, isEmpty);
      expect(entries(), isEmpty);
      expect(frozen.check(project('original')).findings, hasLength(1));
      expect(frozen.check(project('original')).findings, hasLength(1));
    });

    test('new findings never enter an existing baseline automatically', () {
      final frozen = importsRule().freeze(store: baseline)..check(project('original'));
      final before = baseline.content;
      expect(frozen.check(project('extra_import')).findings, hasLength(1));
      expect(frozen.check(project('extra_import')).findings, hasLength(1));
      expect(baseline.content, before);
    });

    test('an initially empty baseline rejects later findings', () {
      final frozen = importsRule().freeze(store: baseline);
      expect(frozen.check(project('clean')).findings, isEmpty);
      expect(entries(), isEmpty);
      expect(frozen.check(project('original')).findings, hasLength(1));
      expect(entries(), isEmpty);
    });

    test('read-only checks neither create a baseline nor record fixes', () {
      final rule = importsRule();
      final readOnly = rule.freeze(store: baseline, updateMode: FreezeUpdateMode.readOnly);
      expect(() => readOnly.check(project('original')), throwsStateError);
      expect(baseline.content, isNull);
      rule.freeze(store: baseline).check(project('original'));
      final before = baseline.content;
      expect(readOnly.check(project('clean')).findings, isEmpty);
      expect(baseline.content, before);
      expect(readOnly.check(project('original')).findings, isEmpty);
      expect(baseline.writes, 1);
    });

    test('creation can be disabled independently of pruning', () {
      final rule = importsRule();
      final frozen = rule.freeze(store: baseline, createIfMissing: false);
      expect(() => frozen.check(project('original')), throwsStateError);
      expect(baseline.content, isNull);
      rule.freeze(store: baseline).check(project('original'));
      frozen.check(project('clean'));
      expect(entries(), isEmpty);
    });

    test('partial snapshots retain entries for unscanned files', () {
      final frozen = importsRule().freeze(store: baseline)..check(project('with_extra'));
      final before = baseline.content;
      expect(entries(), hasLength(2));
      expect(frozen.check(project('with_extra', 'lib/extra')).findings, hasLength(1));
      expect(baseline.content, before);
      expect(frozen.check(project('with_extra')).findings, isEmpty);
    });

    test('filtered dependencies and broken targets never establish a fix in an analyzed source', () {
      final rule = Heimdall.classes()
          .that()
          .haveTypeName('Api')
          .should()
          .notDependOnClassesThat(
            HeimdallPredicate('are forbidden', (target, _) => target.name == 'Forbidden'),
          );
      final frozen = rule.freeze(store: baseline);
      final original = project('dependency_before');
      expect(frozen.check(original).findings, hasLength(1));
      final before = baseline.content;
      final partial = HeimdallFileImporter(
        useCache: false,
        importOptions: [PathPredicateImportOption((path) => path.endsWith('legacy.dart'))],
      ).importPath('$fixture/dependency_before/lib');
      expect(partial.files, hasLength(1));
      expect(partial.parseErrors, isEmpty);
      expect(rule.check(partial).findings, isEmpty);
      expect(frozen.check(partial).findings, isEmpty);
      expect(baseline.content, before);
      final broken = project('dependency_broken');
      expect(broken.parseErrors, isNotEmpty);
      expect(rule.check(broken).findings, isEmpty);
      frozen.check(broken);
      expect(baseline.content, before);
      expect(frozen.check(original).findings, isEmpty);
      frozen.check(project('dependency_fixed'));
      expect(entries(), isEmpty);
      expect(frozen.check(original).findings, hasLength(1));
    });

    test('root-sensitive native messages retain console locations and become new findings on root changes', () {
      const source = 'test/importer_fixtures/basic_project';
      final rule = Heimdall.dependencies().noFilesShouldImportPackageSrc('sample');
      final frozen = rule.freeze(store: baseline);
      final fromLib = importer.importPath('$source/lib');
      final first = frozen.check(fromLib).findings.single;
      expect(first.filePath, fromLib.fileByRelativePath('src/data/user_repository.dart')!.absolutePath);
      expect(first.toString(), startsWith('${first.filePath}:${first.line}: '));
      expect(first.message, startsWith('src/data/user_repository.dart '));
      expect(entries().single['filePath'], 'src/data/user_repository.dart');
      final before = baseline.content;
      expect(frozen.check(fromLib).findings, isEmpty);
      final changed = frozen.check(importer.importPath(source));
      expect(changed.findings.single.message, startsWith('lib/src/data/user_repository.dart '));
      expect(baseline.content, before);
      expect(frozen.check(fromLib).findings, isEmpty);
    });

    test('partial snapshots retain project-wide findings', () {
      final rule = HeimdallRule<HeimdallProject>(
        selector: (project) => [project],
        predicate: HeimdallPredicate('all', (_, _) => true),
        condition: HeimdallCondition(
          'no Legacy declarations',
          (project, _) => HeimdallFindings(
            subject: project,
            passed: !project.declarations.any((declaration) => declaration.name == 'Legacy'),
          ),
        ),
      );
      final frozen = rule.freeze(store: baseline, algorithm: FreezeAlgorithm.ignoreLocation)..check(project('project_before'));
      final before = baseline.content;
      expect(frozen.check(project('project_before', 'lib/extra')).findings, isEmpty);
      expect(baseline.content, before);
      expect(frozen.check(project('project_before')).findings, isEmpty);
      frozen.check(project('project_fixed'));
      expect(entries(), isEmpty);
      expect(frozen.check(project('project_before')).findings, hasLength(1));
    });

    test('parse failures are not evidence of a fix', () {
      final frozen = importsRule().freeze(store: baseline)..check(project('original'));
      final before = baseline.content;
      final broken = project('broken');
      expect(broken.parseErrors, isNotEmpty);
      frozen.check(broken);
      expect(baseline.content, before);
      expect(frozen.check(project('original')).findings, isEmpty);
    });

    test('global ignores do not erase accepted occurrences', () {
      final frozen = importsRule().freeze(store: baseline)..check(project('double'));
      final before = baseline.content;
      HeimdallConfiguration.addIgnoredViolationPattern('forbidden URI');
      try {
        expect(frozen.check(project('double')).findings, isEmpty);
        expect(baseline.content, before);
      } finally {
        HeimdallConfiguration.clearIgnoredViolationPatterns();
      }
      expect(frozen.check(project('double')).findings, isEmpty);
    });

    HeimdallRule<HeimdallSourceFile> locatedRule(int line, int column) => Heimdall.files().should().satisfy(
      HeimdallCondition(
        'custom',
        (file, _) => HeimdallFindings(
          subject: file,
          passed: false,
          findings: [
            HeimdallValidationInfo(filePath: file.absolutePath, line: line, column: column, message: 'custom'),
          ],
        ),
      ),
    );

    test('strict matching rejects positions inside comments', () {
      final frozen = locatedRule(2, 5).freeze(store: baseline, onMissingIdentity: FreezeIdentityFallback.fail);
      expect(() => frozen.check(project('marker')), throwsStateError);
      expect(baseline.content, isNull);
    });

    test('strict matching rejects ambiguous lines without a column', () {
      final rule = Heimdall.classes().should().satisfy(
        HeimdallCondition(
          'custom',
          (declaration, _) => HeimdallFindings(
            subject: declaration,
            passed: false,
            findings: [HeimdallValidationInfo(filePath: declaration.sourcePath, line: declaration.line, message: 'custom')],
          ),
        ),
      );
      final frozen = rule.freeze(store: baseline, algorithm: FreezeAlgorithm.structural, onMissingIdentity: FreezeIdentityFallback.fail);
      expect(() => frozen.check(project('ambiguous')), throwsStateError);
      expect(baseline.content, isNull);
    });

    for (final algorithm in [FreezeAlgorithm.tokens, FreezeAlgorithm.structural]) {
      for (final pair in [('parameters_before', 'parameters_after'), ('parameters_named', 'parameters_named_shifted')]) {
        test('${algorithm.name} freezes a native multiline parameter diagnostic without a column (${pair.$1})', () {
          const sourceImporter = HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions.none());
          final original = sourceImporter.importPath('$fixture/${pair.$1}/lib');
          final shifted = sourceImporter.importPath('$fixture/${pair.$2}/lib');
          final frozen = Heimdall.code().publicSignaturesShouldNotUseDynamic().freeze(
            store: baseline,
            algorithm: algorithm,
            onMissingIdentity: FreezeIdentityFallback.fail,
          );
          final first = frozen.check(original).findings.single;
          expect(first.message, 'accept has public dynamic parameter value');
          expect(first.column, isNull);
          expect((jsonDecode(entries().single['key'] as String) as List).first, algorithm.name);
          final before = baseline.content;
          expect(frozen.check(original).findings, isEmpty);
          expect(frozen.check(shifted).findings, isEmpty);
          expect(baseline.content, before);
          expect(baseline.writes, 1);
        });
      }
    }

    test('line-only parameter diagnostics remain strict when multiple parameters share a line', () {
      final original = const HeimdallFileImporter(
        useCache: false,
        referenceOptions: ReferenceImportOptions.none(),
      ).importPath('$fixture/parameters_ambiguous/lib');
      final frozen = Heimdall.code().publicSignaturesShouldNotUseDynamic().freeze(
        store: baseline,
        onMissingIdentity: FreezeIdentityFallback.fail,
      );
      expect(() => frozen.check(original), throwsStateError);
      expect(baseline.content, isNull);
    });

    test('inconsistent identity coverage is rejected without a write', () {
      final frozen = importsRule().freeze(store: baseline)..check(project('original'));
      final value = saved();
      (value['entries'] as List).single['filePath'] = 'lib/other.dart';
      baseline.content = jsonEncode(value);
      final before = baseline.content;
      expect(() => frozen.check(project('original')), throwsFormatException);
      expect(baseline.content, before);
    });

    test('nonportable or external baseline paths are rejected without a write', () {
      final frozen = importsRule().freeze(store: baseline)..check(project('original'));
      final valid = saved();
      final originalEntry = entries().single as Map<String, dynamic>;
      for (final path in [
        'C:/checkout/lib/legacy.dart',
        '/checkout/lib/legacy.dart',
        r'freeze_test\lib\legacy.dart',
        '../other/lib/legacy.dart',
        'lib/../legacy.dart',
      ]) {
        final identity = jsonDecode(originalEntry['key'] as String) as List;
        identity[2] = path;
        final invalid = jsonEncode({
          ...valid,
          'entries': [
            {...originalEntry, 'key': jsonEncode(identity), 'filePath': path},
          ],
        });
        baseline.content = invalid;
        expect(() => frozen.check(project('original')), throwsFormatException, reason: path);
        expect(baseline.content, invalid);
      }
    });

    test('missing identities can fall back or fail', () {
      final rule = Heimdall.classes().that().haveTypeName('Missing').should().beFinal();
      final strict = rule.freeze(store: baseline, onMissingIdentity: FreezeIdentityFallback.fail);
      expect(() => strict.check(project('class_before')), throwsStateError);
      expect(baseline.content, isNull);
      final fallback = rule.freeze(store: baseline);
      expect(fallback.check(project('class_before')).findings, hasLength(1));
      final report = fallback.check(project('class_before'));
      expect(report.findings, isEmpty);
      report.assertNoFindings();
    });

    test('custom identity separates diagnostic identity from its message', () {
      var message = 'old presentation';
      final rule = HeimdallRule<HeimdallProject>(
        selector: (project) => [project],
        predicate: HeimdallPredicate('all', (_, _) => true),
        condition: HeimdallCondition(
          'custom',
          (project, _) => HeimdallFindings(
            subject: project,
            passed: false,
            findings: [HeimdallValidationInfo(message: message)],
          ),
        ),
      );
      final frozen = rule.freeze(
        store: baseline,
        algorithmsByDiagnostic: {'custom.code': FreezeAlgorithm.structural},
        identityProvider: (_, _) => const FreezeIdentity(diagnosticId: 'custom.code', symbolId: 'stable-symbol', targetId: 'target'),
        identityVersion: '1',
        onMissingIdentity: FreezeIdentityFallback.fail,
      );
      expect(frozen.check(project('original')).findings.single.message, 'old presentation');
      message = 'new presentation';
      expect(frozen.check(project('original')).findings, isEmpty);
      expect(rule.check(project('original')).findings.single.message, 'new presentation');
    });

    test('storage and provider options reject invalid combinations', () {
      final rule = importsRule();
      expect(rule.freeze, throwsArgumentError);
      expect(() => rule.freeze(store: baseline, storePath: 'baseline.json'), throwsArgumentError);
      expect(() => rule.freeze(storePath: ''), throwsArgumentError);
      expect(() => rule.freeze(store: baseline, identityProvider: (_, _) => null), throwsArgumentError);
      expect(() => rule.freeze(store: baseline, identityVersion: '1'), throwsArgumentError);
      expect(() => rule.freeze(store: baseline, ruleId: ' '), throwsArgumentError);
      expect(() => rule.freeze(store: baseline, algorithmsByDiagnostic: {'code': FreezeAlgorithm.structural}), throwsArgumentError);
    });

    test('custom identity fields must be nonempty when supplied', () {
      for (final identity in [const FreezeIdentity(diagnosticId: ' '), const FreezeIdentity(symbolId: ''), const FreezeIdentity(targetId: ' ')]) {
        final frozen = importsRule().freeze(store: baseline, identityProvider: (_, _) => identity, identityVersion: '1');
        expect(() => frozen.check(project('original')), throwsArgumentError);
        expect(baseline.content, isNull);
      }
    });

    test('custom structural owners retain inferred expression targets', () {
      final frozen = importsRule().freeze(
        store: baseline,
        algorithm: FreezeAlgorithm.structural,
        identityProvider: (_, _) => const FreezeIdentity(symbolId: 'import-policy'),
        identityVersion: '1',
      )..check(project('original'));
      expect(frozen.check(project('io')).findings, hasLength(1));
    });

    test('complete custom identities are unchanged when location context becomes available', () {
      var located = false;
      final rule = Heimdall.files().should().satisfy(
        HeimdallCondition(
          'custom',
          (file, _) => HeimdallFindings(
            subject: file,
            passed: false,
            findings: [
              HeimdallValidationInfo(filePath: file.absolutePath, line: located ? 1 : null, column: located ? 8 : null, message: 'custom'),
            ],
          ),
        ),
      );
      final frozen = rule.freeze(
        store: baseline,
        algorithm: FreezeAlgorithm.structural,
        identityProvider: (_, _) => const FreezeIdentity(diagnosticId: 'custom', symbolId: 'symbol', targetId: 'target'),
        identityVersion: '1',
        onMissingIdentity: FreezeIdentityFallback.fail,
      );
      final original = project('original');
      frozen.check(original);
      final before = baseline.content;
      located = true;
      expect(frozen.check(original).findings, isEmpty);
      expect(baseline.content, before);
      located = false;
      expect(frozen.check(original).findings, isEmpty);
      expect(baseline.writes, 1);
    });

    final hostRoot = project('original').rootPath;
    final windows = hostRoot.startsWith(r'\\') || hostRoot.length > 1 && hostRoot[1] == ':';
    test('Windows root case aliases preserve paths identities and baseline bytes', () {
      final original = project('original');
      final alias = project('original', 'LIB');
      expect(alias.rootPath, original.rootPath);
      expect(alias.files.single.absolutePath, original.files.single.absolutePath);
      final frozen = importsRule().freeze(store: baseline)..check(original);
      final before = baseline.content;
      expect(frozen.check(alias).findings, isEmpty);
      expect(baseline.content, before);
      expect(baseline.writes, 1);
    }, skip: !windows);

    test('named local closures have distinct structural owners', () {
      final frozen = locatedRule(2, 15).freeze(store: baseline, algorithm: FreezeAlgorithm.structural)..check(project('closure_a'));
      expect(frozen.check(project('closure_b')).findings, hasLength(1));
    });

    test('configuration changes do not modify an existing baseline', () {
      final rule = importsRule();
      rule.freeze(store: baseline).check(project('original'));
      final before = baseline.content;
      for (final changed in [
        rule.freeze(store: baseline, algorithm: FreezeAlgorithm.structural),
        rule.freeze(store: baseline, ruleId: 'other'),
        rule.freeze(store: baseline, ignoreComments: false),
        rule.freeze(store: baseline, ignoreWhitespace: false),
        rule.freeze(store: baseline, onMissingIdentity: FreezeIdentityFallback.fail),
        rule.freeze(store: baseline, identityProvider: (_, _) => null, identityVersion: '1'),
      ]) {
        expect(() => changed.check(project('original')), throwsStateError);
        expect(baseline.content, before);
      }
    });

    test('provider failure does not partially update the baseline', () {
      var fail = false;
      final frozen = importsRule().freeze(
        store: baseline,
        identityProvider: (_, _) {
          if (fail) {
            throw StateError('provider failed');
          }
          return null;
        },
        identityVersion: '1',
      )..check(project('original'));
      final before = baseline.content;
      fail = true;
      expect(() => frozen.check(project('original')), throwsStateError);
      expect(baseline.content, before);
    });

    test('legacy and malformed JSON are rejected without a write', () {
      final frozen = importsRule().freeze(store: baseline)..check(project('original'));
      final valid = saved();
      final duplicateEntries = [...entries(), ...entries()];
      for (final content in [
        '["legacy finding"]',
        '{invalid JSON',
        'null',
        jsonEncode({...valid, 'version': 2}),
        jsonEncode({...valid, 'version': 999}),
        jsonEncode({
          ...valid,
          'entries': [
            {'key': 'x', 'filePath': 'lib/legacy.dart', 'count': 0},
          ],
        }),
        jsonEncode({...valid, 'entries': duplicateEntries}),
      ]) {
        baseline.content = content;
        expect(() => frozen.check(project('original')), throwsFormatException);
        expect(baseline.content, content);
      }
    });

    test('JSON object key order does not affect configuration matching', () {
      final frozen = importsRule().freeze(store: baseline)..check(project('original'));
      final value = saved();
      final config = value['configuration'] as Map<String, dynamic>;
      value['configuration'] = Map<String, dynamic>.fromEntries(config.entries.toList().reversed);
      baseline.content = jsonEncode(value);
      expect(frozen.check(project('original')).findings, isEmpty);
    });
  });
}
