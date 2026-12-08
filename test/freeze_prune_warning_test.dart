import 'dart:async';
import 'dart:convert';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

import 'support/memory_freeze_store.dart';

void main() {
  const fixture = 'test/importer_fixtures/freeze';
  const importer = HeimdallFileImporter(useCache: false);
  late MemoryFreezeStore baseline;

  setUp(() => baseline = MemoryFreezeStore());

  HeimdallProject project(String variant, [String root = 'lib']) => importer.importPath('$fixture/$variant/$root');
  HeimdallRule<HeimdallSourceFile> rule() => Heimdall.files().should().notImportUriMatching(RegExp(r'^dart:(mirrors|io)$'));

  test('missing scope files warn once while preserving all accepted entries', () {
    final frozen = rule().freeze(store: baseline, ruleId: 'forbidden-imports')..check(project('with_extra'));
    final before = baseline.content;
    final messages = _capturePrints(() => frozen.check(project('clean')).assertNoFindings());

    expect(messages, hasLength(1));
    expect(messages.single, startsWith('[heimdall_test] WARNING:'));
    expect(messages.single, contains('"forbidden-imports" (memory baseline)'));
    expect(messages.single, contains('1 file(s) from the original scope "lib" were not imported: extra/other.dart'));
    expect(messages.single, contains('Deletion cannot be distinguished from a partial import'));
    expect(messages.single, contains('Existing entries were preserved'));
    expect(baseline.content, before);
    expect(baseline.writes, 1);
    expect((jsonDecode(baseline.content!) as Map<String, dynamic>)['entries'], hasLength(2));

    // The warning does not change the existing acceptance policy.
    expect(frozen.check(project('with_extra')).findings, isEmpty);
  });

  test('filtered existing files are described as unimported rather than deleted', () {
    final frozen = rule().freeze(store: baseline)..check(project('with_extra'));
    final before = baseline.content;
    final filtered = HeimdallFileImporter(
      useCache: false,
      importOptions: [PathPredicateImportOption((path) => path.endsWith('legacy.dart'))],
    ).importPath('$fixture/with_extra/lib');
    final messages = _capturePrints(() => frozen.check(filtered).assertNoFindings());

    expect(messages, hasLength(1));
    expect(messages.single, contains('were not imported: extra/other.dart'));
    expect(baseline.content, before);
    expect(baseline.writes, 1);
  });

  test('changed scan roots warn without hiding new findings', () {
    final frozen = rule().freeze(store: baseline)..check(project('with_extra'));
    final before = baseline.content;
    final messages = _capturePrints(() {
      expect(frozen.check(project('with_extra', 'lib/extra')).findings, hasLength(1));
    });

    expect(messages, hasLength(1));
    expect(messages.single, contains('the scan root changed from "lib" to "lib/extra"'));
    expect(baseline.content, before);
    expect(baseline.writes, 1);
  });

  test('parse errors explain why apparent fixes cannot be pruned', () {
    final frozen = rule().freeze(store: baseline)..check(project('original'));
    final before = baseline.content;
    final messages = _capturePrints(() => frozen.check(project('broken')).assertNoFindings());

    expect(messages, hasLength(1));
    expect(messages.single, contains('the imported project has parse errors'));
    expect(baseline.content, before);
    expect(baseline.writes, 1);
  });

  test('active global ignores explain blocked pruning', () {
    final frozen = rule().freeze(store: baseline)..check(project('original'));
    final before = baseline.content;
    HeimdallConfiguration.addIgnoredViolationPattern('forbidden URI');
    try {
      final messages = _capturePrints(() => frozen.check(project('original')).assertNoFindings());

      expect(messages, hasLength(1));
      expect(messages.single, contains('global ignore patterns are active'));
      expect(baseline.content, before);
      expect(baseline.writes, 1);
    } finally {
      HeimdallConfiguration.clearIgnoredViolationPatterns();
    }
  });

  test('multiple blockers produce only one warning per check', () {
    final frozen = rule().freeze(store: baseline)..check(project('with_extra'));
    final before = baseline.content;
    HeimdallConfiguration.addIgnoredViolationPattern('forbidden URI');
    try {
      final messages = _capturePrints(() => frozen.check(project('broken')).assertNoFindings());

      expect(messages, hasLength(1));
      expect(messages.single, contains('global ignore patterns are active'));
      expect(baseline.content, before);
    } finally {
      HeimdallConfiguration.clearIgnoredViolationPatterns();
    }
  });

  test('creation unchanged entries and successful pruning do not warn', () {
    final frozen = rule().freeze(store: baseline);
    final messages = _capturePrints(() {
      expect(frozen.check(project('original')).findings, hasLength(1));
      frozen.check(project('original')).assertNoFindings();
      frozen.check(project('clean')).assertNoFindings();
      expect(frozen.check(project('original')).findings, hasLength(1));
    });

    expect(messages, isEmpty);
    expect(baseline.writes, 2);
  });

  test('read-only checks do not warn about skipped pruning', () {
    rule().freeze(store: baseline).check(project('with_extra'));
    final before = baseline.content;
    final frozen = rule().freeze(store: baseline, updateMode: FreezeUpdateMode.readOnly);
    final messages = _capturePrints(() => frozen.check(project('clean')).assertNoFindings());

    expect(messages, isEmpty);
    expect(baseline.content, before);
    expect(baseline.writes, 1);
  });
}

List<String> _capturePrints(void Function() action) {
  final messages = <String>[];
  runZoned(action, zoneSpecification: ZoneSpecification(print: (_, _, _, message) => messages.add(message)));
  return messages;
}
