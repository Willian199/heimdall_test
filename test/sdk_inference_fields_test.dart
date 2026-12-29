import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

import 'code_fixtures/sdk_inference/static.dart' as native;

Type _type<T>() => T;

Type _fieldType<T>(T Function(native.Fields) read) => T;

Type _typeOfShadow<T>(T Function(native.Shadow<String>) read) => T;

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/sdk_inference');
  setUpAll(() => expect(project.parseErrors, isEmpty));

  for (final (name, expected, expectedType, actual) in [
    ('absentPrefixed', 'int?', _type<int?>(), _fieldType((f) => f.absentPrefixed)),
    ('shadowed', 'Object?', _type<Object?>(), _typeOfShadow((f) => f.shadowed)),
    ('absentLeft', 'int?', _type<int?>(), _fieldType((f) => f.absentLeft)),
    ('absentRight', 'int?', _type<int?>(), _fieldType((f) => f.absentRight)),
    ('throwing', 'int', _type<int>(), _fieldType((f) => f.throwing)),
    ('normalMap', 'Map<String, int>', _type<Map<String, int>>(), _fieldType((f) => f.normalMap)),
    ('conditionalMap', 'Map<String, int>', _type<Map<String, int>>(), _fieldType((f) => f.conditionalMap)),
    ('loopMap', 'Map<String, int>', _type<Map<String, int>>(), _fieldType((f) => f.loopMap)),
    ('spreadMap', 'Map<String, int>', _type<Map<String, int>>(), _fieldType((f) => f.spreadMap)),
    ('mixedMap', 'Map<String, int>', _type<Map<String, int>>(), _fieldType((f) => f.mixedMap)),
    ('staticIndex', 'int?', _type<int?>(), _fieldType((f) => f.staticIndex)),
    ('staticFirst', 'int', _type<int>(), _fieldType((f) => f.staticFirst)),
    ('staticFuture', 'int', _type<int>(), _fieldType((f) => f.staticFuture)),
    ('syncFor', 'int', _type<int>(), _fieldType((f) => f.syncFor)),
    ('asyncFor', 'Future<String>', _type<Future<String>>(), _fieldType((f) => f.asyncFor)),
    ('directFuture', 'int', _type<int>(), _fieldType((f) => f.directFuture)),
  ]) {
    test('$name retains $expected', () {
      expect(actual, expectedType);
      final report = Heimdall.fields().that().haveName(name).should().haveDeclaredFieldTypeName(expected, strictNullability: true).check(project);
      expect(report.checkedCount, 1);
      report.assertNoFindings();
    });
  }

  test('await resolves the Future<int> supertype of the task', () {
    expect(_fieldType((f) => f.staticAwait), _type<Future<int> Function()>());
    final report = Heimdall.fields()
        .that()
        .haveName('staticAwait')
        .should()
        .haveDeclaredFieldTypeAssignableTo(
          'Future<int!> Function()',
          allowDynamicDowncast: false,
        )
        .check(project);
    expect(report.checkedCount, 1);
    report.assertNoFindings();
  });
}
