// Run explicitly: dart test test/plugin_fixtures/native_suite.dart --reporter json
// Includes intentional failures; not part of normal _test.dart discovery.
import 'dart:async';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/importer_fixtures/basic_project');
  var attempts = 0;
  final outcomes = _Policy('Outcomes', [
    HeimdallPluginRule(name: 'passes', check: (_) => _report('passes')),
    HeimdallPluginRule(
      name: 'throws',
      check: (_) {
        Zone.current.print('callback:throws');
        throw StateError('intentional callback exception');
      },
    ),
    HeimdallPluginRule(
      name: 'skipped',
      skip: 'Disabled for this fixture',
      check: (_) => throw StateError('Skipped callback executed'),
    ),
    HeimdallPluginRule(
      name: 'retried',
      retry: 1,
      timeout: const Duration(seconds: 5),
      check: (_) {
        attempts++;
        Zone.current.print('callback:retried:$attempts');
        if (attempts == 1) {
          throw StateError('intentional first attempt failure');
        }
        return _report('retried');
      },
    ),
    HeimdallPluginRule(
      name: 'empty selection',
      check: (_) {
        Zone.current.print('callback:empty');
        return const HeimdallReport(description: 'manual empty selection', checkedCount: 0, findings: []);
      },
    ),
    HeimdallPluginRule(
      name: 'findings',
      check: (_) => const HeimdallReport(
        description: 'intentional finding',
        checkedCount: 1,
        findings: [HeimdallValidationInfo(message: 'fixture violation')],
      ),
    ),
    HeimdallPluginRule(
      name: 'evaluated empty',
      check: (_) => HeimdallReport.evaluated(description: 'already filtered', checkedCount: 0, findings: []),
    ),
  ]);
  _Composite('Architecture', [
    _Policy('Source', [
      Heimdall.code().shouldParse().check,
      Heimdall.code().shouldNotImportDartMirrors().check,
    ]),
    _Composite('Nested', [outcomes]),
  ]).check(project).assertNoFindings();

  final freezeProject = const HeimdallFileImporter(useCache: false).importPath('test/importer_fixtures/freeze/original/lib');
  final rule = Heimdall.files().should().notImportUriMatching(RegExp(r'^dart:(mirrors|io)$'));
  final frozen = rule.freeze(
    storePath: 'test/importer_fixtures/freeze/baselines/original.json',
    createIfMissing: false,
    updateMode: FreezeUpdateMode.readOnly,
  );
  _Policy('Frozen', [frozen.check]).check(freezeProject).assertNoFindings();

  group('Ignore regression', () {
    setUp(() => HeimdallConfiguration.addIgnoredViolationPattern('predicate matched no items'));
    tearDown(HeimdallConfiguration.clearIgnoredViolationPatterns);
    _Policy('Ignored', [
      Heimdall.classes().that().resideInPath('absent/**').should().haveTypeNameEndingWith('Repository').check,
    ]).check(project).assertNoFindings();
  });
}

HeimdallReport _report(String name) {
  Zone.current.print('callback:$name');
  return HeimdallReport(description: name, checkedCount: 1, findings: const []);
}

final class _Policy extends HeimdallPlugin {
  const _Policy(String name, this.rules) : super(name: name);

  @override
  final Iterable<HeimdallCheck> rules;
}

final class _Composite extends CompositeHeimdallPlugin {
  const _Composite(String name, this.plugins) : super(name: name);

  @override
  final Iterable<HeimdallPlugin> plugins;
}
