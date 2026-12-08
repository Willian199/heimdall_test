import 'dart:async';
import 'dart:convert';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

import 'support/memory_freeze_store.dart';

void main() {
  const fixture = 'test/importer_fixtures/freeze';
  const importer = HeimdallFileImporter(useCache: false);
  const mode = FreezeUpdateMode.pruneMissingFiles;
  late MemoryFreezeStore baseline;

  setUp(() => baseline = MemoryFreezeStore());

  HeimdallProject project(String variant, [String root = 'lib']) => importer.importPath('$fixture/$variant/$root');
  HeimdallRule<HeimdallSourceFile> rule() => Heimdall.files().should().notImportUriMatching(RegExp(r'^dart:(mirrors|io)$'));
  Map<String, dynamic> saved() => jsonDecode(baseline.content!) as Map<String, dynamic>;
  List<dynamic> entries() => saved()['entries'] as List<dynamic>;

  test('deleted files no longer block pruning fixes in the remaining files', () {
    final frozen = rule().freeze(store: baseline, updateMode: mode);
    expect(frozen.check(project('with_extra')).findings, hasLength(2));
    final messages = _capturePrints(() => frozen.check(project('clean')).assertNoFindings());

    expect(messages, isEmpty);
    expect(entries(), isEmpty);
    expect(saved()['scope'], {
      'root': 'lib',
      'files': ['legacy.dart'],
    });
    expect(baseline.writes, 2);
    expect(frozen.check(project('original')).findings, hasLength(1));
    expect(entries(), isEmpty);
    expect(baseline.writes, 2);
  });

  test('dropping a missing file preserves accepted findings in retained files', () {
    final frozen = rule().freeze(store: baseline, updateMode: mode)..check(project('with_extra'));
    frozen.check(project('original')).assertNoFindings();

    expect(entries(), hasLength(1));
    expect((entries().single as Map<String, dynamic>)['filePath'], 'legacy.dart');
    expect((saved()['scope'] as Map<String, dynamic>)['files'], ['legacy.dart']);
    expect(baseline.writes, 2);

    // Bringing the dropped file back introduces a new violation.
    expect(frozen.check(project('with_extra')).findings.single.filePath, endsWith('other.dart'));
    expect(entries(), hasLength(1));
  });

  test('existing files excluded by importer filters are also dropped', () {
    final frozen = rule().freeze(store: baseline, updateMode: mode)..check(project('with_extra'));
    final filtered = HeimdallFileImporter(
      useCache: false,
      importOptions: [PathPredicateImportOption((path) => path.endsWith('legacy.dart'))],
    ).importPath('$fixture/with_extra/lib');
    final messages = _capturePrints(() => frozen.check(filtered).assertNoFindings());

    expect(messages, isEmpty);
    expect(entries(), hasLength(1));
    expect((saved()['scope'] as Map<String, dynamic>)['files'], ['legacy.dart']);
    expect(frozen.check(project('with_extra')).findings, hasLength(1));
  });

  test('scope is updated when a removed file had no selected violations', () {
    final selected = Heimdall.files().that().resideInPath('legacy.dart').should().notImportUri('dart:mirrors');
    final frozen = selected.freeze(store: baseline, updateMode: mode)..check(project('with_extra'));
    final accepted = entries();
    frozen.check(project('original')).assertNoFindings();

    expect(entries(), accepted);
    expect((saved()['scope'] as Map<String, dynamic>)['files'], ['legacy.dart']);
    expect(baseline.writes, 2);
    frozen.check(project('original')).assertNoFindings();
    expect(baseline.writes, 2);

    // The refreshed scope also works if the caller switches back to the default.
    selected.freeze(store: baseline).check(project('clean')).assertNoFindings();
    expect(entries(), isEmpty);
  });

  test('newly imported files update scope without accepting new findings', () {
    final frozen = rule().freeze(store: baseline, updateMode: mode)..check(project('original'));
    final accepted = entries();
    expect(frozen.check(project('with_extra')).findings, hasLength(1));

    expect(entries(), accepted);
    expect((saved()['scope'] as Map<String, dynamic>)['files'], ['extra/other.dart', 'legacy.dart']);
    expect(baseline.writes, 2);
    expect(frozen.check(project('with_extra')).findings, hasLength(1));
    expect(baseline.writes, 2);
  });

  test('a violation moved to a renamed file remains new', () {
    final frozen = rule().freeze(store: baseline, updateMode: mode)..check(project('original'));
    expect(frozen.check(project('renamed')).findings.single.filePath, endsWith('renamed.dart'));

    expect(entries(), isEmpty);
    expect((saved()['scope'] as Map<String, dynamic>)['files'], ['renamed.dart']);
    expect(frozen.check(project('renamed')).findings, hasLength(1));
    expect(baseline.writes, 2);
  });

  test('scope-only changes are saved for an empty baseline', () {
    final frozen = Heimdall.files().should().haveNoParseErrors().freeze(store: baseline, updateMode: mode);
    frozen.check(project('with_extra')).assertNoFindings();
    frozen.check(project('original')).assertNoFindings();

    expect(entries(), isEmpty);
    expect((saved()['scope'] as Map<String, dynamic>)['files'], ['legacy.dart']);
    expect(baseline.writes, 2);
  });

  test('an empty imported snapshot drops entries and preserves empty-selection failures', () {
    final frozen = rule().freeze(store: baseline, updateMode: mode)..check(project('original'));
    final empty = HeimdallFileImporter(
      useCache: false,
      importOptions: [PathPredicateImportOption((_) => false)],
    ).importPath('$fixture/original/lib');
    final report = frozen.check(empty);

    expect(entries(), isEmpty);
    expect((saved()['scope'] as Map<String, dynamic>)['files'], isEmpty);
    expect(report.checkedCount, 0);
    expect(report.assertNoFindings, throwsStateError);
    expect(baseline.writes, 2);
  });

  test('switching from the default mode reuses the existing baseline', () {
    rule().freeze(store: baseline).check(project('with_extra'));
    final configuration = saved()['configuration'];
    rule().freeze(store: baseline, updateMode: mode, createIfMissing: false).check(project('clean')).assertNoFindings();

    expect(entries(), isEmpty);
    expect(saved()['configuration'], configuration);
    expect(saved()['version'], 1);
  });

  test('a changed scan root still blocks updates', () {
    final frozen = rule().freeze(store: baseline, updateMode: mode)..check(project('with_extra'));
    final before = baseline.content;
    final messages = _capturePrints(() {
      expect(frozen.check(project('with_extra', 'lib/extra')).findings, hasLength(1));
    });

    expect(messages.single, contains('the scan root changed'));
    expect(baseline.content, before);
    expect(baseline.writes, 1);
  });

  test('parse errors still block dropping missing files', () {
    final frozen = rule().freeze(store: baseline, updateMode: mode)..check(project('with_extra'));
    final before = baseline.content;
    final messages = _capturePrints(() => frozen.check(project('broken')).assertNoFindings());

    expect(messages.single, contains('parse errors'));
    expect(baseline.content, before);
    expect(baseline.writes, 1);
  });

  test('global ignores still block dropping missing files', () {
    final frozen = rule().freeze(store: baseline, updateMode: mode)..check(project('with_extra'));
    final before = baseline.content;
    HeimdallConfiguration.addIgnoredViolationPattern('forbidden URI');
    try {
      final messages = _capturePrints(() => frozen.check(project('clean')).assertNoFindings());
      expect(messages.single, contains('global ignore patterns'));
      expect(baseline.content, before);
      expect(baseline.writes, 1);
    } finally {
      HeimdallConfiguration.clearIgnoredViolationPatterns();
    }
  });
}

List<String> _capturePrints(void Function() action) {
  final messages = <String>[];
  runZoned(action, zoneSpecification: ZoneSpecification(print: (_, _, _, message) => messages.add(message)));
  return messages;
}
