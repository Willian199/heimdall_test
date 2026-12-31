import 'dart:async';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/sdk/compilation_unit_member_extension.dart';
import 'package:test/test.dart';

import 'code_fixtures/sdk_inference/contracts.dart' as native;

Type _fieldType<T>(T Function(native.Contracts) read) => T;

Type _type<T>() => T;

void main() {
  const root = 'test/code_fixtures/sdk_inference';
  final project = const HeimdallFileImporter(useCache: false).importPath(root);
  setUpAll(() => expect(project.parseErrors, isEmpty));

  HeimdallMember field(HeimdallProject scope, String name) =>
      scope.members.singleWhere((member) => member.owner.name == 'Contracts' && member.isField && member.name == name);

  void check(String name, String query, bool expected) {
    final report = Heimdall.fields()
        .that()
        .haveName(name)
        .should()
        .haveDeclaredFieldTypeAssignableTo(query, allowDynamicDowncast: false)
        .check(project);
    expect(report.checkedCount, 1);
    expect(report.findings.isEmpty, expected, reason: '$name as $query');
  }

  for (final (name, query, actual, expected) in [
    ('emptyList', 'core.List<dynamic>', _fieldType((f) => f.emptyList), _type<List<dynamic>>()),
    ('emptyMap', 'core.Map<dynamic, dynamic>', _fieldType((f) => f.emptyMap), _type<Map<dynamic, dynamic>>()),
    ('typedSet', 'core.Set<int>', _fieldType((f) => f.typedSet), _type<Set<int>>()),
    ('typedMap', 'core.Map<String, int>', _fieldType((f) => f.typedMap), _type<Map<String, int>>()),
    ('copied', 'core.List<int>', _fieldType((f) => f.copied), _type<List<int>>()),
    ('loop', 'core.List<int>', _fieldType((f) => f.loop), _type<List<int>>()),
    ('syncValues', 'core.Iterable<int>', _fieldType((f) => f.syncValues), _type<Iterable<int>>()),
    ('asyncValues', 'async.Stream<String>', _fieldType((f) => f.asyncValues), _type<Stream<String>>()),
    ('asyncLoop', 'async.Stream<String>', _fieldType((f) => f.asyncLoop), _type<Stream<String>>()),
    ('awaited', 'async.Future<int?> Function()', _fieldType((f) => f.awaited), _type<Future<int?> Function()>()),
    ('rawAwait', 'async.Future<dynamic> Function()', _fieldType((f) => f.rawAwait), _type<Future<dynamic> Function()>()),
    ('localAwait', 'async.Future<Future<int>> Function()', _fieldType((f) => f.localAwait), _type<Future<native.Future<int>> Function()>()),
    ('localUnion', 'async.Future<FutureOr<int>> Function()', _fieldType((f) => f.localUnion), _type<Future<native.FutureOr<int>> Function()>()),
    ('trace', 'core.StackTrace', _fieldType((f) => f.trace), _type<StackTrace>()),
    ('signal', 'core.Enum', _fieldType((f) => f.signal), native.Signal),
    ('shape', 'core.Record', _fieldType((f) => f.shape), _type<(int, {String label})>()),
  ]) {
    test('$name resolves the SDK contract despite a local homonym', () {
      expect(actual, expected);
      check(name, query, true);
      check(name, query.substring(query.indexOf('.') + 1), false);
    });
  }

  test('a synchronous SDK lookup leaves the caller microtask queue untouched', () async {
    final fresh = const HeimdallFileImporter(useCache: false).importPath(root);
    var ran = false;
    scheduleMicrotask(() => ran = true);
    final type = fresh.staticTypes.field(field(fresh, 'typedSet'));
    expect(type?.text, 'Set<int>');
    expect(ran, isFalse);
    await Future<void>.value();
    expect(ran, isTrue);
  });

  test('bottom from syntax and the local homonym have distinct identities', () {
    expect(_fieldType((f) => f.bottomJoin), int);
    expect(_fieldType((f) => f.localJoin), _type<Object?>());
    check('bottomJoin', 'int!', true);
    check('shadowedThrow', 'int!', true);
    check('localJoin', 'int?', false);
    check('assertedNull', 'int!', true);
    final shadow = project.declarations.singleWhere((item) => item.name == 'Shadow').node;
    expect(shadow.sdkTypeName('Never', project), isNull);
    expect(shadow.sdkTypeName('core.Never', project), 'Never');
  });

  test('the union keeps nullability on the written branch', () {
    expect(project.staticTypes.field(field(project, 'rawAwait'))?.function?.returnType.text, 'Future<dynamic>');
    check('nullableValue', 'Either<int?>', true);
    check('nullableValue', 'Either<int!>?', false);
    check('nullableFuture', 'Either<int!>?', true);
    check('nullableFuture', 'Either<int!>!', false);
    check('union', 'async.Future<int?>', false);
    check('union', 'FutureOr<int?>', false);
  });

  test('structural types preserve labels, generic bounds and returns', () {
    check('shape', '(int, {String label})', true);
    check('shape', '(int, {String other})', false);
    check('callable', 'core.Function', true);
    check('callable', 'U Function<U extends num>(U, {required String label})', true);
    check('callable', 'String Function<U extends num>(U, {required String label})', false);
    check('callable', 'U Function<U extends int>(U, {required String label})', false);
    check('callable', 'U Function<U extends num>(U, {required String other})', false);
  });

  test('an enum exposes its implicit ancestor to name filters', () {
    final report = Heimdall.classes().that().haveTypeName('Signal').should().beAssignableToTypeNameEndingWith('Enum').check(project);
    expect(report.checkedCount, 1);
    report.assertNoFindings();
  });

  test('each language contract is linked only in its defining SDK library', () {
    final types = project.languageTypes;
    for (final contract in [types.list, types.set, types.map, types.iterable, types.stackTrace, types.enumBase, types.record, types.function]) {
      expect(contract?.instantiate().library?.uri, 'dart:core');
    }
    for (final contract in [types.future, types.union, types.stream]) {
      expect(contract?.instantiate().library?.uri, 'dart:async');
    }
    final onlyAsync = HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions(sdkLibraries: ['dart:async'])).importPath(root);
    expect(onlyAsync.languageTypes.list, isNull);
    expect(onlyAsync.languageTypes.bottomName, isNull);
    expect(onlyAsync.languageTypes.future?.instantiate().library?.uri, 'dart:async');
  });

  test('denied contracts stay unknown even if a local type has the same name', () {
    final denied = const HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions.none()).importPath(root);
    for (final name in ['emptyList', 'typedMap', 'typedSet', 'trace', 'syncValues', 'asyncValues', 'awaited']) {
      expect(denied.staticTypes.field(field(denied, name)), isNull, reason: name);
    }
    final partial = HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions(sdkLibraries: ['dart:core'])).importPath(root);
    expect(partial.staticTypes.field(field(partial, 'asyncValues')), isNull);
    expect(partial.staticTypes.field(field(partial, 'emptyList'))?.library?.uri, 'dart:core');
  });
}
