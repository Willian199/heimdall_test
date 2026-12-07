import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

import 'support/memory_freeze_store.dart';

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/importer_fixtures/basic_project');

  group('Plugin planning', () {
    test('DSL checks preserve metadata and work as typed callbacks', () {
      final rule = Heimdall.code().shouldParse().as('source parses').because('syntax matters');
      final check = rule.check;
      // Intentionally verify implicit conversion used by existing callback APIs.
      // ignore: implicit_call_tearoffs, omit_local_variable_types
      final HeimdallReport Function(HeimdallProject) callback = check;
      expect(check.description, 'source parses, because syntax matters');
      expect(identical(check, rule.check), isTrue);
      expect(callback(project).description, check.description);
      check(project).assertNoFindings();
    });

    test('check metadata and planning never evaluate a condition', () {
      var evaluations = 0;
      final rule = Heimdall.files().should().satisfy(
        HeimdallCondition('count evaluations', (file, _) {
          evaluations++;
          return HeimdallFindings(subject: file, passed: true);
        }),
      );
      _Policy('Files', [rule.check]).check(project);
      expect(evaluations, 0);
      rule.check(project).assertNoFindings();
      expect(evaluations, project.files.length);
    });

    test('custom checks receive the exact supplied project', () {
      HeimdallProject? observed;
      final rule = HeimdallPluginRule(
        name: 'identity',
        check: (received) {
          observed = received;
          return _report();
        },
      );
      _Policy('Identity', [rule]).check(project);
      expect(observed, isNull);
      rule(project).assertNoFindings();
      expect(identical(observed, project), isTrue);
    });

    test('metadata can wrap a DSL check without repeating its description', () {
      final check = Heimdall.code().shouldParse().check;
      final configured = HeimdallPluginRule.fromCheck(check, skip: 'Under review', retry: 2, timeout: const Duration(seconds: 3));
      expect(configured.description, check.description);
      expect(configured.skip, 'Under review');
      expect(configured.retry, 2);
      expect(configured.timeout, const Duration(seconds: 3));
      configured(project).assertNoFindings();
    });

    test('freeze checks expose metadata without reading or writing a store', () {
      final store = _CountingStore();
      final rule = Heimdall.code().shouldParse().as('frozen parse');
      final frozen = rule.freeze(store: store);
      final check = frozen.check;
      // Keep covering implicit conversion for frozen checks as well as DSL rules.
      // ignore: implicit_call_tearoffs, omit_local_variable_types
      final HeimdallReport Function(HeimdallProject) callback = check;
      _Policy('Frozen', [check]).check(project);
      expect(check.description, rule.description);
      expect(store.reads, 0);
      expect(store.writes, 0);
      callback(project).assertNoFindings();
      expect(store.reads, 1);
      expect(store.writes, 1);
    });

    test('freeze check executes the frozen rule rather than its original', () {
      final source = const HeimdallFileImporter(useCache: false).importPath('test/importer_fixtures/freeze/original/lib');
      final baseline = MemoryFreezeStore();
      final rule = Heimdall.code().shouldNotImportDartMirrors();
      final frozen = rule.freeze(store: baseline);
      expect(frozen.check(source).findings, isNotEmpty);
      final check = frozen.check;
      expect(rule.check(source).findings, isNotEmpty);
      check(source).assertNoFindings();
    });

    test('simple plugin must declare at least one rule', () {
      expect(() => const _Policy('Empty', []).check(project), throwsArgumentError);
    });

    test('composite must declare at least one child', () {
      expect(() => const _Composite('Empty', []).check(project), throwsArgumentError);
    });

    for (final name in ['', ' ', ' padded', 'padded ', 'line\nbreak', 'tab\tname', 'control\u0000', 'line\u2028break']) {
      test('rejects invalid plugin and rule names ${name.codeUnits}', () {
        expect(() => _Policy(name, [_check('valid')]).check(project), throwsArgumentError);
        expect(() => _Policy('Valid', [_check(name)]).check(project), throwsArgumentError);
        expect(
          () => _Composite(name, [
            _Policy('Child', [_check('valid')]),
          ]).check(project),
          throwsArgumentError,
        );
      });
    }

    test('duplicate names identify both declarations', () {
      final plugin = _Policy('Root', [_check('same'), _check('same')]);
      expect(
        () => plugin.check(project),
        throwsA(isA<ArgumentError>().having((error) => error.message, 'message', allOf(contains('rules[0]'), contains('rules[1]')))),
      );
    });

    test('different group paths cannot collide in native test names', () {
      final plugin = _Composite('Root', [
        _Policy('A B', [_check('C')]),
        _Policy('A', [_check('B C')]),
      ]);
      expect(() => plugin.check(project), throwsArgumentError);
    });

    test('cycles are rejected by object identity', () {
      final children = <HeimdallPlugin>[];
      final plugin = _Composite('Cycle', children);
      children.add(plugin);
      expect(() => plugin.check(project), throwsA(isA<ArgumentError>().having((error) => error.message, 'message', contains('cycle'))));
    });

    test('indirect cycles are rejected', () {
      final children = <HeimdallPlugin>[];
      final root = _Composite('Root', children);
      children.add(_Composite('Nested', [root]));
      expect(() => root.check(project), throwsArgumentError);
    });

    test('reused children are materialized once with independent paths', () {
      var ruleReads = 0;
      final shared = _LazyPolicy('Shared', () {
        ruleReads++;
        return [_check('check')];
      });
      final root = _Composite('Root', [
        _Composite('Left', [shared]),
        _Composite('Right', [shared]),
      ]);
      expect(() => root.check(project), returnsNormally);
      expect(ruleReads, 1);
      root.check(project);
      expect(ruleReads, 2, reason: 'A new plan snapshots declarations again.');
    });

    test('invalid last child never evaluates earlier checks', () {
      var calls = 0;
      final root = _Composite('Root', [
        _Policy('First', [
          HeimdallPluginRule(
            name: 'first',
            check: (_) {
              calls++;
              return _report();
            },
          ),
        ]),
        const _Policy('Invalid', []),
      ]);
      expect(() => root.check(project), throwsArgumentError);
      expect(calls, 0);
    });

    test('rejects invalid native metadata during planning', () {
      for (final rule in [
        HeimdallPluginRule(name: 'skip', check: (_) => _report(), skip: ''),
        HeimdallPluginRule(name: 'skip', check: (_) => _report(), skip: 'line\nbreak'),
        HeimdallPluginRule(name: 'retry', check: (_) => _report(), retry: -1),
        HeimdallPluginRule(name: 'timeout', check: (_) => _report(), timeout: Duration.zero),
        HeimdallPluginRule(name: 'timeout', check: (_) => _report(), timeout: const Duration(seconds: -1)),
      ]) {
        expect(() => _Policy('Invalid metadata', [rule]).check(project), throwsArgumentError);
      }
    });

    test('registration inside an executing test is rejected by the framework', () {
      final plan = _Policy('Too late', [_check('check')]).check(project);
      expect(plan.assertNoFindings, throwsStateError);
    });
  });

  // These declarations also exercise the public API with real native groups.
  final checks = <HeimdallCheck>[Heimdall.code().shouldParse().as('snapshot parses').check];
  final plugins = <HeimdallPlugin>[_Policy('Source', checks)];
  final snapshot = _Composite('Snapshot', plugins).check(project);
  checks.clear();
  plugins.clear();
  snapshot.assertNoFindings();

  test('a plan cannot register its tests twice', () {
    expect(snapshot.assertNoFindings, throwsStateError);
  });

  final shared = _Policy('Shared', [Heimdall.code().shouldParse().check]);
  _Composite('Native composition', [
    _Composite('Left', [shared]),
    _Composite('Right', [shared]),
  ]).check(project).assertNoFindings();

  _Policy('Exact project', [
    HeimdallPluginRule(
      name: 'same snapshot',
      check: (received) {
        if (!identical(received, project)) {
          throw StateError('Plugin substituted the project.');
        }
        return _report();
      },
    ),
  ]).check(project).assertNoFindings();
}

HeimdallReport _report() => const HeimdallReport(description: 'custom report', checkedCount: 1, findings: []);

HeimdallCheck _check(String name) => HeimdallCheck(description: name, check: (_) => _report());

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

final class _LazyPolicy extends HeimdallPlugin {
  const _LazyPolicy(String name, this._declarations) : super(name: name);

  final Iterable<HeimdallCheck> Function() _declarations;

  @override
  Iterable<HeimdallCheck> get rules => _declarations();
}

final class _CountingStore implements FreezeBaselineStore {
  int reads = 0;
  int writes = 0;
  String? content;

  @override
  String get description => 'counting baseline';

  @override
  String? read() {
    reads++;
    return content;
  }

  @override
  void write(String value) {
    writes++;
    content = value;
  }
}
