import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

import 'code_fixtures/type_review_two/cases.dart' as native;

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/type_review_two');

  MemberPredicateBuilder constructor(String owner) => Heimdall.constructors().that().areDeclaredInClassesThat(
    HeimdallPredicate('declared in $owner', (item, _) => item.name == owner),
  );

  test('the compiler confirms the inferred constructor parameter types', () {
    expect(native.PositionalChild.new, isA<native.PositionalChild Function(String, native.Cubit<int>?)>());
    expect(native.InferredField.new, isA<native.InferredField Function(native.Cubit<int>)>());
    expect(native.PositionalChild('label', null).value, isNull);
    expect(native.RecordChild((T: 1, value: null)).value.T, 1);
    expect(native.CallbackChild(const native.Box((outer: null, callback: native.identity))).box.value.callback<int>(1), 1);
    expect(native.CastField(null).value, isNull);
    expect(native.ShadowFactory('').value, '');
    expect(native.DeepChild([null]).value.single, isNull);
    expect(native.InferredChild(const native.Box(null)).value.value, isNull);
  });

  test('own positional parameters do not shift super parameter inference', () {
    constructor('PositionalChild').should().receiveParameterTypeName('Cubit').check(project).assertNoFindings();
    constructor('PositionalChild').should().receiveParameterTypeName('Cubit<int>?', strictNullability: true).check(project).assertNoFindings();
  });

  test('field-formal parameters use the inferred field type', () {
    constructor('InferredField').should().receiveParameterTypeName('Cubit<int>', strictNullability: true).check(project).assertNoFindings();
  });

  test('generic substitution preserves named record field labels', () {
    constructor(
      'RecordChild',
    ).should().receiveParameterTypeName('({int T, Cubit<int>? value})', strictNullability: true).check(project).assertNoFindings();
  });

  test('generic function parameters shadow class parameters during substitution', () {
    constructor('CallbackChild')
        .should()
        .receiveParameterTypeName('Box<({Cubit<int>? outer, T Function<T>(T) callback})>', strictNullability: true)
        .check(project)
        .assertNoFindings();
  });

  test('casts can provide the inferred field-formal parameter type', () {
    constructor('CastField').should().receiveParameterTypeName('Cubit<int>?', strictNullability: true).check(project).assertNoFindings();
  });

  test('a method shadowing a constructor is not inferred as that type', () {
    constructor('ShadowFactory').should().notReceiveParameterTypeName('Cubit').check(project).assertNoFindings();
  });

  test('bindings compose through multiple super-parameter declarations', () {
    constructor('DeepChild').should().receiveParameterTypeName('List<Cubit<int>?>', strictNullability: true).check(project).assertNoFindings();
  });

  test('inferred field types use the inherited class bindings', () {
    constructor('InferredChild').should().receiveParameterTypeName('Box<Cubit<int>?>', strictNullability: true).check(project).assertNoFindings();
  });

  test('files and classes reuse the corrected parameter inference', () {
    final files = Heimdall.noFiles().should().receiveParameterTypeName('Cubit').check(project);
    final classes = Heimdall.noClasses().should().receiveParameterTypeName('Cubit').check(project);
    final members = Heimdall.noMembers().should().receiveParameterTypeName('Cubit').check(project);
    expect(files.findings, hasLength(3));
    expect(classes.findings, hasLength(3));
    expect(members.findings, hasLength(3));
    for (final report in [files, classes, members]) {
      for (final finding in report.findings) {
        expect(finding.filePath, isNotNull);
        expect(finding.line, isNotNull);
        expect(finding.column, isNotNull);
      }
    }
  });
}
