import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

import 'code_fixtures/type_scope_review/child.dart' as native;
import 'code_fixtures/type_scope_review/first_types.dart' as first;
import 'code_fixtures/type_scope_review/futures.dart' as futures;
import 'code_fixtures/type_scope_review/second_types.dart' as second;

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/type_scope_review');
  MemberPredicateBuilder method(String name) => Heimdall.methods().that().haveName(name);
  MemberPredicateBuilder child() => Heimdall.constructors().that().areDeclaredInClassesThat(
    HeimdallPredicate('Child constructor', (item, _) => item.name == 'Child'),
  );

  test('fixtures parse and the compiler confirms generic parameter origins', () {
    Heimdall.code().shouldParse().check(project).assertNoFindings();
    expect(native.Child.new, isA<native.Child Function(Map<second.Token, first.Token>)>());
    expect(native.Child({second.Token(): first.Token()}).values, hasLength(1));
    native.Methods().nullable<native.Cubit>(null);
    native.Methods().nested<native.Cubit>([null]);
    expect(futures.nullableUnion(null), isNull);
    expect(futures.nullableValueUnion(null), isNull);
    expect(futures.nullableScalar(null), isNull);
  });

  test('each substituted super parameter argument keeps its own library scope', () {
    child().should().receiveParameterAssignableTo('Map<local.Token, first.Token>').check(project).assertNoFindings();
    child().should().notReceiveParameterAssignableTo('Map<first.Token, first.Token>').check(project).assertNoFindings();
    child().should().notReceiveParameterAssignableTo('Map<local.Token, local.Token>').check(project).assertNoFindings();
  });

  test('method generic bounds retain nullable suffixes and nested arguments', () {
    method('nullable').should().receiveParameterAssignableTo('Cubit?').check(project).assertNoFindings();
    method('nullable').should().notReceiveParameterAssignableTo('Cubit!').check(project).assertNoFindings();
    method('nested').should().receiveParameterAssignableTo('List<Cubit?>').check(project).assertNoFindings();
    method('nested').should().notReceiveParameterAssignableTo('List<Cubit!>').check(project).assertNoFindings();
  });

  test('constructor queries retain singleton records in explicit generic arguments', () {
    method('unnamed').should().callConstructorWithArguments('TupleBox<(int,)>').check(project).assertNoFindings();
    method('unnamed').should().callConstructorWithArguments('TupleBox<(int?,)>').check(project).assertNoFindings();
    method('unnamed').should().notCallConstructorWithArguments('TupleBox<(int?,)>', strictNullability: true).check(project).assertNoFindings();
    method('unnamed').should().notCallConstructorWithArguments('TupleBox<(String,)>').check(project).assertNoFindings();
    method('named').should().callConstructorWithArguments('TupleBox<(int,)>', constructorName: 'named').check(project).assertNoFindings();
    Heimdall.files().that().haveName('shapes.dart').should().callConstructorWithArguments('TupleBox<(int,)>').check(project).assertNoFindings();
  });

  test('annotation queries retain singleton records in generic arguments', () {
    Heimdall.classes().that().haveTypeName('Annotated').should().beAnnotatedWith('Tag<(int,)>').check(project).assertNoFindings();
  });

  test('nested callback signatures retain singleton records in all type-name families', () {
    const name = 'TupleBox<(int,) Function((int,))>';
    Heimdall.fields().that().haveName('field').should().haveDeclaredFieldTypeName(name).check(project).assertNoFindings();
    method('result').should().haveReturnType('$name?', strictNullability: true).check(project).assertNoFindings();
    method('parameter').should().receiveParameterTypeName(name).check(project).assertNoFindings();
    Heimdall.classes().that().haveTypeName('Shapes').should().receiveParameterTypeName(name).check(project).assertNoFindings();
    Heimdall.files().that().haveName('shapes.dart').should().receiveParameterTypeName(name).check(project).assertNoFindings();
  });

  test('FutureOr queries constrain the union and its value independently', () {
    final future = Heimdall.fields().that().haveName('future');
    future.should().haveDeclaredFieldTypeAssignableTo('FutureOr<int>?').check(project).assertNoFindings();
    future.should().notHaveDeclaredFieldTypeAssignableTo('FutureOr<int?>').check(project).assertNoFindings();
    future.should().haveDeclaredFieldTypeAssignableTo('FutureOr<int!>?').check(project).assertNoFindings();
    future.should().haveDeclaredFieldTypeAssignableTo('FutureOr<NullableNumber>').check(project).assertNoFindings();
    future.should().haveDeclaredFieldTypeAssignableTo('FutureOr<int>').check(project).assertNoFindings();
    future.should().notHaveDeclaredFieldTypeAssignableTo('FutureOr<int>!').check(project).assertNoFindings();
    Heimdall.fields().that().haveName('value').should().haveDeclaredFieldTypeAssignableTo('FutureOr<int>?').check(project).assertNoFindings();
    Heimdall.fields().that().haveName('union').should().haveDeclaredFieldTypeAssignableTo('FutureOr<num>').check(project).assertNoFindings();
  });
}
