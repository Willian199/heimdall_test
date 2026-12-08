import 'dart:convert';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

import 'support/memory_freeze_store.dart';

void main() {
  const importer = HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions.none());
  final original = importer.importPath('test/importer_fixtures/freeze/documented_before/lib');
  final relocated = importer.importPath('test/importer_fixtures/freeze/documented_shifted/lib');

  test('native alternative messages are portable at creation, including nested details', () {
    final pathCondition = Heimdall.classes().should().resideInAnyPath(['data/**', 'repositories/**']).condition;
    final rules = [
      Heimdall.classes().should().satisfy(pathCondition.or(pathCondition)),
      Heimdall.classes().should().resideInAnyPathMatching([RegExp('^data/'), RegExp('^repositories/')]),
      Heimdall.classes().should().resideOutsideOfAtLeastOnePath(['service.dart', '**']),
      Heimdall.members().should().haveNameEqualToAnyOf(['missingA', 'missingB']),
      Heimdall.members().should().resideOutsideOfAtLeastOnePath(['service.dart', '**']),
      Heimdall.files().should().resideOutsideOfAtLeastOnePath(['service.dart', '**']),
      Heimdall.files().should().containAnySource(['missingA', 'missingB']),
      Heimdall.files().should().declareAnyConstructor(['alpha', 'beta'], className: 'UserService'),
    ];
    for (final rule in rules) {
      final store = MemoryFreezeStore();
      final frozen = rule.freeze(store: store);
      final report = frozen.check(original);
      expect(report.findings, isNotEmpty);
      final saved = jsonDecode(store.content!) as Map<String, dynamic>;
      expect(saved['scope'], {
        'root': 'lib',
        'files': ['service.dart'],
      });

      void checkIdentity(List<dynamic> identity, HeimdallValidationInfo finding) {
        expect(identity[2], 'service.dart');
        expect(identity[3], finding.message);
        expect(finding.message, isNot(contains(original.packageRootPath)));
        expect(finding.message, isNot(contains(original.packageRootPath.replaceAll(r'\', '/'))));
        expect(finding.message, isNot(matches(RegExp(r':\d+(?::\d+)?'))));
        expect(identity[0], isNot('exactLocation'));
        if (identity.length == 7) {
          final alternatives = identity[6] as List;
          expect(alternatives.length, finding.alternatives.length);
          for (var index = 0; index < alternatives.length; index++) {
            final details = alternatives[index] as List;
            final findings = finding.alternatives[index].findings;
            expect(details.length, findings.length);
            for (var detail = 0; detail < details.length; detail++) {
              checkIdentity(details[detail] as List, findings[detail]);
            }
          }
        }
      }

      final entries = saved['entries'] as List;
      for (final entry in entries) {
        final key = jsonDecode(entry['key'] as String) as List;
        final finding = report.findings.firstWhere((finding) => finding.message == key[3]);
        expect(finding.filePath, original.files.single.absolutePath);
        checkIdentity(key, finding);
      }
      final before = store.content;
      expect(frozen.check(relocated).findings, isEmpty);
      expect(store.content, before);
    }
  });

  for (final pathStyle in ['native', 'slashes', 'uri', 'relative']) {
    test('custom display text uses explicit stable IDs for portable identity ($pathStyle)', () {
      final condition = HeimdallCondition<HeimdallDeclaration>('have a valid name', (item, _) {
        final path = switch (pathStyle) {
          'slashes' => item.sourcePath.replaceAll(r'\', '/'),
          'uri' => Uri.file(item.sourcePath).toString(),
          'relative' => item.relativePath,
          _ => item.sourcePath,
        };
        return HeimdallFindings(
          subject: item,
          passed: false,
          findings: [
            HeimdallValidationInfo.forSubject(item, '$path:${item.line}:${item.location.columnNumber}: ${item.name} is invalid'),
          ],
        );
      });
      final rule = Heimdall.classes().should().satisfy(HeimdallCondition.anyOf([condition.or(condition), condition]));
      final store = MemoryFreezeStore();
      final frozen = rule.freeze(
        store: store,
        identityProvider: (_, _) => const FreezeIdentity(diagnosticId: 'custom.invalid-name'),
        identityVersion: '1',
      );
      final first = frozen.check(original);
      expect(first.findings.first.alternatives.first.findings.single.alternatives.first.findings.single.message, matches(RegExp(r':\d+:\d+:')));
      final entries = (jsonDecode(store.content!) as Map<String, dynamic>)['entries'] as List;
      void checkIdentity(List<dynamic> identity) {
        expect(identity[3], 'custom.invalid-name');
        if (identity.length == 7) {
          for (final alternative in identity[6] as List) {
            for (final detail in alternative as List) {
              checkIdentity(detail as List);
            }
          }
        }
      }

      for (final entry in entries) {
        checkIdentity(jsonDecode(entry['key'] as String) as List);
      }
      expect(store.content, isNot(contains(original.packageRootPath.replaceAll(r'\', r'\\'))));
      final before = store.content;
      expect(frozen.check(relocated).findings, isEmpty);
      expect(store.content, before);
    });
  }

  test('freeze treats diagnostic text as opaque, preserving code literals and numeric values', () {
    const message = 'expected literal ./config.dart:12:3 and ratio 1:2';
    final rule = Heimdall.files().should().satisfy(
      HeimdallCondition('custom', (file, _) {
        return HeimdallFindings(subject: file, passed: false, findings: [HeimdallValidationInfo.forSubject(file, message)]);
      }),
    );
    final store = MemoryFreezeStore();
    final frozen = rule.freeze(store: store)..check(original);
    final entries = (jsonDecode(store.content!) as Map<String, dynamic>)['entries'] as List;
    final key = jsonDecode(entries.single['key'] as String) as List;
    expect(key[3], message);
    expect(frozen.check(relocated).findings, isEmpty);
  });

  test('exactLocation explicitly retains line and column matching', () {
    final store = MemoryFreezeStore();
    final frozen = Heimdall.classes().should().haveTypeName('Missing').freeze(store: store, algorithm: FreezeAlgorithm.exactLocation)
      ..check(original);
    expect(frozen.check(relocated).findings, isNotEmpty);
    final entries = (jsonDecode(store.content!) as Map<String, dynamic>)['entries'] as List;
    for (final entry in entries) {
      final key = jsonDecode(entry['key'] as String) as List;
      expect(key[0], 'exactLocation');
      expect(key[5], isA<List<dynamic>>());
    }
  });

  test('the default fallback does not persist line or column when syntax is unavailable', () {
    final rule = Heimdall.files().should().satisfy(
      HeimdallCondition('custom', (file, _) {
        return HeimdallFindings(
          subject: file,
          passed: false,
          findings: [
            HeimdallValidationInfo(filePath: file.absolutePath, line: 1, column: 2, message: 'custom'),
          ],
        );
      }),
    );
    final store = MemoryFreezeStore();
    final frozen = rule.freeze(store: store)..check(original);
    final entries = (jsonDecode(store.content!) as Map<String, dynamic>)['entries'] as List;
    final key = jsonDecode(entries.single['key'] as String) as List;
    expect(key[0], 'ignoreLocation');
    expect(key[3], 'custom');
    expect(key[5], isEmpty);
    expect(frozen.check(relocated).findings, isEmpty);
  });

  test('exactLocation fallback retains positions only when explicitly configured', () {
    final rule = Heimdall.files().should().satisfy(
      HeimdallCondition('custom', (file, _) {
        final line = file.content.startsWith('// Header') ? 3 : 1;
        return HeimdallFindings(
          subject: file,
          passed: false,
          findings: [
            HeimdallValidationInfo(filePath: file.absolutePath, line: line, column: 2, message: 'custom'),
          ],
        );
      }),
    );
    final store = MemoryFreezeStore();
    final frozen = rule.freeze(store: store, onMissingIdentity: FreezeIdentityFallback.exactLocation)..check(original);
    final entries = (jsonDecode(store.content!) as Map<String, dynamic>)['entries'] as List;
    final key = jsonDecode(entries.single['key'] as String) as List;
    expect(key[0], 'exactLocation');
    expect(key[3], 'custom');
    expect(key[5], [1, 2]);
    expect(frozen.check(relocated).findings, hasLength(1));
  });
}
