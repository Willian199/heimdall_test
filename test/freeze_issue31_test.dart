import 'dart:convert';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

import 'support/memory_freeze_store.dart';

void main() {
  const importer = HeimdallFileImporter(useCache: false);
  final projects = <String, HeimdallProject>{};
  HeimdallProject project(String variant) => projects.putIfAbsent(
    variant,
    () => importer.importPath('test/importer_fixtures/freeze/issue31_$variant/lib'),
  );

  final keywordCondition = HeimdallCondition<HeimdallDeclaration>('be a repository', (declaration, _) {
    final keyword = declaration.node.firstTokenAfterCommentAndMetadata;
    final location = declaration.file.lineInfo.getLocation(keyword.offset);
    return HeimdallFindings(
      subject: declaration,
      passed: false,
      findings: [
        HeimdallValidationInfo(
          message: '${declaration.name} is not a repository',
          filePath: declaration.sourcePath,
          line: location.lineNumber,
          column: location.columnNumber,
        ),
      ],
    );
  });
  final paths = Heimdall.classes().should().resideInAnyPath(['data/**', 'repositories/**']).condition;
  final rules = <String, HeimdallRule<dynamic>>{
    'class names': Heimdall.classes().should().haveTypeNameEndingWith('Repository'),
    'member calls': Heimdall.members().should().notCallMethod('print'),
    'anyOf paths': Heimdall.classes().should().satisfy(paths),
    'nested or and anyOf': Heimdall.classes().should().satisfy(paths.or(paths).or(paths)),
    'custom location at class keyword': Heimdall.classes().should().satisfy(keywordCondition),
  };

  for (final rule in rules.entries) {
    for (final strict in [false, true]) {
      test('issue #31: ${rule.key} survives header insertion and reworded documentation (strict: $strict)', () {
        final store = MemoryFreezeStore();
        final frozen = strict ? rule.value.freeze(store: store, onMissingIdentity: FreezeIdentityFallback.fail) : rule.value.freeze(store: store);
        final first = frozen.check(project('before'));
        expect(first.findings, hasLength(2));
        expect(
          first.findings.map((finding) => finding.line).toList()..sort((left, right) => left!.compareTo(right!)),
          rule.key == 'member calls' ? [4, 10] : [2, 9],
        );
        final saved = jsonDecode(store.content!) as Map<String, dynamic>;
        expect(saved['scope'], {
          'root': 'lib',
          'files': ['src/user_service.dart'],
        });

        void validateIdentity(List<dynamic> identity) {
          // The fix must produce real tokens, not hide the problem with a fallback.
          expect(identity[0], 'tokens');
          expect(identity[2], 'src/user_service.dart');
          final tokens = identity[5] as List;
          final keyword = rule.key == 'member calls' ? 'void' : 'class';
          expect(tokens, contains(equals(['token', keyword])));
          expect(tokens.where((dynamic token) => token[0] == 'comment'), isEmpty);
          expect(tokens.any((dynamic token) => (token[1] as String).contains('///')), isFalse);
          if (identity.length == 7) {
            for (final alternative in identity[6] as List) {
              for (final detail in alternative as List) {
                validateIdentity(detail as List);
              }
            }
          }
        }

        for (final entry in saved['entries'] as List) {
          validateIdentity(jsonDecode(entry['key'] as String) as List);
        }
        expect(store.content, isNot(contains(project('before').packageRootPath.replaceAll(r'\', r'\\'))));
        final baseline = store.content;
        final readOnly = strict
            ? rule.value.freeze(store: store, updateMode: FreezeUpdateMode.readOnly, onMissingIdentity: FreezeIdentityFallback.fail)
            : rule.value.freeze(store: store, updateMode: FreezeUpdateMode.readOnly);
        for (final variant in ['before', 'shifted', 'reworded']) {
          readOnly.check(project(variant)).assertNoFindings();
        }
        expect(store.content, baseline);
        expect(store.writes, 1);
        expect(readOnly.check(project('renamed')).findings, hasLength(1));
        if (rule.key == 'member calls') {
          expect(readOnly.check(project('signature')).findings, hasLength(1));
        }
      });
    }
  }

  test('issue #31: explicit comment comparison still detects documentation edits', () {
    for (final rule in [rules['class names']!, rules['member calls']!, rules['custom location at class keyword']!]) {
      final store = MemoryFreezeStore();
      final frozen = rule.freeze(store: store, ignoreComments: false, onMissingIdentity: FreezeIdentityFallback.fail)..check(project('before'));
      final before = store.content;
      final readOnly = rule.freeze(
        store: store,
        ignoreComments: false,
        onMissingIdentity: FreezeIdentityFallback.fail,
        updateMode: FreezeUpdateMode.readOnly,
      );
      expect(readOnly.check(project('reworded')).findings, hasLength(1));
      expect(store.content, before);
      expect(frozen.check(project('before')).findings, isEmpty);
    }
  });
}
