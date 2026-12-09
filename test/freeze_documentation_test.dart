import 'dart:convert';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/heimdall_source_file_extension.dart';
import 'package:test/test.dart';

import 'support/memory_freeze_store.dart';

void main() {
  const importer = HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions.none());
  final projects = <String, HeimdallProject>{};
  HeimdallProject project(String variant) => projects.putIfAbsent(
    variant,
    () => importer.importPath('test/importer_fixtures/freeze/documented_$variant/lib'),
  );

  for (final algorithm in [FreezeAlgorithm.tokens, FreezeAlgorithm.structural]) {
    for (final lineOnly in [false, true]) {
      for (final composition in ['single', 'or', 'anyOf']) {
        test('${algorithm.name} freezes documented declarations across checkouts and line shifts ($composition, lineOnly: $lineOnly)', () {
          var condition = HeimdallCondition<HeimdallDeclaration>('be a repository', (item, _) {
            return HeimdallFindings(
              subject: item,
              passed: false,
              findings: [
                HeimdallValidationInfo(
                  filePath: item.sourcePath,
                  line: item.line,
                  column: lineOnly ? null : item.location.columnNumber,
                  message: '${item.name} should be a repository',
                ),
              ],
            );
          });
          condition = switch (composition) {
            'or' => condition.or(condition),
            'anyOf' => HeimdallCondition.anyOf([condition, condition]),
            _ => condition,
          };
          final rule = HeimdallRule<HeimdallDeclaration>(
            selector: (snapshot) => snapshot.declarations,
            predicate: HeimdallPredicate('all declarations', (_, _) => true),
            condition: condition,
          );
          final store = MemoryFreezeStore();
          final frozen = rule.freeze(store: store, algorithm: algorithm, onMissingIdentity: FreezeIdentityFallback.fail);
          final first = frozen.check(project('before'));
          expect(first.findings, isNotEmpty);
          expect(first.findings.length, project('before').declarations.length);
          final before = store.content;
          expect(frozen.check(project('shifted')).findings, isEmpty);
          expect(frozen.check(project('reworded')).findings, isEmpty);
          expect(store.content, before);
          expect(store.writes, 1);
          expect(store.content, isNot(contains(project('before').packageRootPath.replaceAll(r'\', r'\\'))));
          expect(store.content, isNot(contains('exactLocation')));
        });
      }
    }

    test('${algorithm.name} freezes documented members without merging field variables', () {
      final store = MemoryFreezeStore();
      final frozen = Heimdall.members()
          .should()
          .haveNameEqualToAnyOf(['missingA', 'missingB'])
          .freeze(
            store: store,
            algorithm: algorithm,
            onMissingIdentity: FreezeIdentityFallback.fail,
          );
      final first = frozen.check(project('before'));
      expect(first.findings.length, first.checkedCount);
      final entries = (jsonDecode(store.content!) as Map<String, dynamic>)['entries'] as List;
      expect(entries.length, first.checkedCount);
      expect(entries.every((dynamic entry) => entry['count'] == 1), isTrue);
      final before = store.content;
      expect(frozen.check(project('shifted')).findings, isEmpty);
      expect(frozen.check(project('reworded')).findings, isEmpty);
      expect(store.content, before);
    });
  }

  test('native class and member findings freeze with documentation and metadata', () {
    final rules = [
      Heimdall.classes().should().haveTypeNameEndingWith('Repository'),
      Heimdall.methods().should().notCallMethod('print'),
      Heimdall.methods().should().beAnnotatedWithTypeNameMatchingAnyOf([RegExp('MissingA'), RegExp('MissingB')]),
      Heimdall.methods().should().callConstructorTypeNameMatchingAnyOf([RegExp('MissingA'), RegExp('MissingB')]),
      Heimdall.classes().should().resideInAnyPath(['data/**', 'repositories/**']),
      Heimdall.files().should().notDeclareConstructor(className: 'UserService'),
      Heimdall.files().should().satisfy(
        HeimdallCondition('have valid declarations', (file, _) {
          return HeimdallFindings(subject: file, passed: false, findings: [file.nodeFinding(file.declarations.first, 'invalid declaration')]);
        }),
      ),
    ];
    for (final rule in rules) {
      final store = MemoryFreezeStore();
      final frozen = rule.freeze(store: store, onMissingIdentity: FreezeIdentityFallback.fail);
      expect(frozen.check(project('before')).findings, isNotEmpty);
      expect(frozen.check(project('shifted')).findings, isEmpty);
      expect(frozen.check(project('reworded')).findings, isEmpty);
    }
  });

  test('token identities start at code even when custom findings already point after documentation', () {
    final condition = HeimdallCondition<HeimdallDeclaration>('be a repository', (item, _) {
      final location = item.sourceLocationAt(item.node.firstTokenAfterCommentAndMetadata.offset);
      return HeimdallFindings(
        subject: item,
        passed: false,
        findings: [
          HeimdallValidationInfo(
            filePath: item.sourcePath,
            line: location.line,
            column: location.column,
            message: '${item.name} should be a repository',
          ),
        ],
      );
    });
    final store = MemoryFreezeStore();
    final frozen = Heimdall.classes().should().satisfy(condition).freeze(store: store, onMissingIdentity: FreezeIdentityFallback.fail)
      ..check(project('before'));
    expect(store.content, isNot(contains('Loads users.')));
    expect(frozen.check(project('reworded')).findings, isEmpty);
  });

  for (final ignoreComments in [false, true]) {
    test('token identities detect signatures and annotations (ignoreComments: $ignoreComments)', () {
      final rule = Heimdall.methods().that().haveName('load').should().haveName('missing');
      final store = MemoryFreezeStore();
      final frozen = rule.freeze(store: store, ignoreComments: ignoreComments, onMissingIdentity: FreezeIdentityFallback.fail)
        ..check(project('before'));
      expect(frozen.check(project('signature')).findings, hasLength(1));
      expect(frozen.check(project('annotation')).findings, hasLength(1));
    });

    for (final ignoreWhitespace in [false, true]) {
      test('code tokens and documentation remain separate (ignoreComments: $ignoreComments, ignoreWhitespace: $ignoreWhitespace)', () {
        final rule = Heimdall.classes().that().haveTypeName('UserService').should().haveTypeName('Repository');
        final store = MemoryFreezeStore();
        final frozen = rule.freeze(
          store: store,
          ignoreComments: ignoreComments,
          ignoreWhitespace: ignoreWhitespace,
          onMissingIdentity: FreezeIdentityFallback.fail,
        )..check(project('before'));
        final entries = (jsonDecode(store.content!) as Map<String, dynamic>)['entries'] as List;
        final key = jsonDecode(entries.single['key'] as String) as List;
        final tokens = key[5] as List;
        expect(tokens, contains(equals(['token', 'class'])));
        expect(tokens, contains(equals(['token', 'UserService'])));
        expect(tokens, contains(equals(['token', '@'])));
        expect(tokens, isNot(contains(equals(['token', '/// Loads users.']))));
        expect(tokens.where((dynamic token) => token[0] == 'comment').isEmpty, ignoreComments);
        expect(frozen.check(project('reworded')).findings, hasLength(ignoreComments ? 0 : 1));
      });
    }
  }

  test('documentation and added comments participate when ignoreComments is false', () {
    final rule = Heimdall.classes().that().haveTypeName('UserService').should().haveTypeName('Repository');
    final store = MemoryFreezeStore();
    final frozen = rule.freeze(store: store, ignoreComments: false, onMissingIdentity: FreezeIdentityFallback.fail)..check(project('before'));
    expect(frozen.check(project('before')).findings, isEmpty);
    expect(frozen.check(project('shifted')).findings, hasLength(1));
    expect(frozen.check(project('reworded')).findings, hasLength(1));
  });
}
