import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/analysis/type_filter.dart';
import 'package:test/test.dart';

import 'code_fixtures/type_fragment_review/cases.dart' as native;

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/type_fragment_review');

  MemberPredicateBuilder field(String name) => Heimdall.fields().that().haveName(name);
  MemberPredicateBuilder method(String name) => Heimdall.methods().that().haveName(name);

  test('fixtures parse and the compiler confirms alias instantiations', () {
    Heimdall.code().shouldParse().check(project).assertNoFindings();
    final shapes = native.Shapes()
      ..labelled = (T: 1, value: 'value')
      ..callback = native.identity
      ..callbackRecord = (outer: 1, callback: native.identity)
      ..records = [(1,)];
    expect(shapes.labelled, isA<({int T, String value})>());
    expect(shapes.callback<String>('value'), 'value');
    expect(shapes.callbackRecord.callback<String>('value'), 'value');
    expect(shapes.records, isA<List<(num,)>>());
  });

  test('alias substitutions leave record labels intact', () {
    field('labelled').should().haveDeclaredFieldTypeAssignableTo('({int T, String value})').check(project).assertNoFindings();
    field('labelled').should().notHaveDeclaredFieldTypeAssignableTo('({int String, String value})').check(project).assertNoFindings();
  });

  test('nullable aliases retain structural syntax and explicit nullability constraints', () {
    field('nullableLabelled').should().haveDeclaredFieldTypeAssignableTo('({int T, String value})?').check(project).assertNoFindings();
    field('nullableLabelled').should().notHaveDeclaredFieldTypeAssignableTo('({int T, String value})!').check(project).assertNoFindings();
    field('labelled').should().notHaveDeclaredFieldTypeAssignableTo('({int T, String value})?').check(project).assertNoFindings();
    field('labelled').should().haveDeclaredFieldTypeAssignableTo('({int T, String value})!').check(project).assertNoFindings();
    field('nullableLabelled').should().haveDeclaredFieldTypeAssignableTo('({int T, String value})').check(project).assertNoFindings();
  });

  test('function-local binders shadow alias parameters', () {
    field('callback').should().haveDeclaredFieldTypeAssignableTo('U Function<U>(U)').check(project).assertNoFindings();
    field('callback').should().notHaveDeclaredFieldTypeAssignableTo('int Function(int)').check(project).assertNoFindings();
    field('callbackRecord').should().haveDeclaredFieldTypeAssignableTo('({num outer, V Function<V>(V) callback})').check(project).assertNoFindings();
  });

  test('single-field records survive direct, nested and aliased type comparisons', () {
    for (final name in ['records', 'directRecords']) {
      field(name).should().haveDeclaredFieldTypeAssignableTo('List<(num,)>').check(project).assertNoFindings();
      field(name).should().notHaveDeclaredFieldTypeAssignableTo('List<(String,)>').check(project).assertNoFindings();
    }
    field('recordCallback').should().haveDeclaredFieldTypeAssignableTo('(num,) Function((int,))').check(project).assertNoFindings();
  });

  test('nested function binders keep distinct identities', () {
    field('nestedCallback').should().haveDeclaredFieldTypeAssignableTo('A Function<A>(B Function<B>(A, B))').check(project).assertNoFindings();
    field('nestedCallback').should().notHaveDeclaredFieldTypeAssignableTo('A Function<A>(B Function<B>(B, B))').check(project).assertNoFindings();
  });

  test('type filters consume exactly one type and preserve nested markers', () {
    final scope = project.declarations.singleWhere((item) => item.name == 'Shapes').node;
    for (final filter in ['int field;', 'int, other', 'List<int', '(int)', 'void Function({String})', 'T?!', 'int Function<T, T>()']) {
      expect(TypeFilter(filter, scope, null, query: true).read(), isNull, reason: filter);
    }
    field('records').should().haveDeclaredFieldTypeAssignableTo('List<(int!,)!>!').check(project).assertNoFindings();
    field('records').should().notHaveDeclaredFieldTypeAssignableTo('List<(int?,)!>!').check(project).assertNoFindings();
    field('recordCallback').should().haveDeclaredFieldTypeAssignableTo('(int!,)! Function((int!,)!)!').check(project).assertNoFindings();
    field('recordCallback').should().notHaveDeclaredFieldTypeAssignableTo('(int!,)! Function((int?,)!)!').check(project).assertNoFindings();
  });

  test('expression fragments preserve tokens without a surrounding declaration', () {
    method('sum').should().containExpression('first /* ignored */ + second').check(project).assertNoFindings();
    method('sum').should().containExpression('first + second // trailing comment').check(project).assertNoFindings();
    method('text').should().containExpression("'a; b'").check(project).assertNoFindings();
    method('raw').should().containExpression("r'a /* b */ ; c'").check(project).assertNoFindings();
    method('interpolate').should().containExpression(r"'sum = ${n+1}'").check(project).assertNoFindings();
    method('sum').should().containExpression('first/* a /* nested */ b */+second').check(project).assertNoFindings();
    method('sum').should().notContainExpression('fir st + second').check(project).assertNoFindings();
    method('increment').should().containExpression('n ++').check(project).assertNoFindings();
    method('text').should().notContainExpression("'a;b'").check(project).assertNoFindings();
  });

  test('expression queries reject incomplete input and trailing declarations', () {
    for (final source in [
      '',
      '// comment',
      'first +',
      'first /* unclosed',
      'f(1',
      'a]',
      'first + second;',
      'first + second; final injected = 1',
      "'unclosed",
    ]) {
      expect(() => method('sum').should().containExpression(source), throwsArgumentError, reason: source);
    }
  });
}
