import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

import 'code_fixtures/type_resolution/review/consumer.dart' as native_consumers;
import 'code_fixtures/type_resolution/review/dependency.dart' as native_dependency;
import 'code_fixtures/type_resolution/review/setter_consumer.dart' as native_setter;
import 'code_fixtures/type_resolution/review/types.dart' as native;

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/type_resolution/review');
  ClassPredicateBuilder type(String name) => Heimdall.classes().that().haveTypeName(name);

  test('the compiler accepts nested nonrecursive alias instantiations', () {
    expect(native.Values().nested, isA<native.Root<int>>());
    type('Direct').should().notExtend('Identity<Identity<Root<int>>>').check(project).assertNoFindings();
    type('Direct').should().extend('Identity<Identity<Root<int>>>', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    type('Direct').should().beAssignableTo('Identity<Identity<Root<num>>>').check(project).assertNoFindings();
    Heimdall.fields().that().haveName('nested').should().haveDeclaredFieldTypeAssignableTo('Root<num>').check(project).assertNoFindings();
  });

  test('bare generic aliases leave their parameters unconstrained while preserving fixed arguments', () {
    type('Direct').should().notExtend('Identity').check(project).assertNoFindings();
    type('Direct').should().extend('Identity', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    type('Direct').should().extend('RootAlias', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    type('Direct').should().beAssignableTo('RootAlias').check(project).assertNoFindings();
    type('IntPair').should().extend('StringPair', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    type('WrongPair').should().notExtend('StringPair', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    type('WrongPair').should().notBeAssignableTo('StringPair').check(project).assertNoFindings();
    type('IntPair').should().notExtend('StringPair<num>', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    type('IntPair').should().beAssignableTo('StringPair<num>').check(project).assertNoFindings();
    type('Direct').should().extend('IntRoot', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    type('Direct').should().notExtend('Identity<Root<num>>', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    type('RecordOwner').should().extend('RecordRoot', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    type('CallbackOwner').should().extend('CallbackRoot', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    type('CallbackOwner').should().beAssignableTo('CallbackRoot').check(project).assertNoFindings();
  });

  test('the compiler confirms the scoped types and setter barrel used in the regressions', () {
    expect(native_consumers.Callback(), isA<native_dependency.Root<native_dependency.Token Function()>>());
    expect(native_setter.SetterConsumer(), isA<native_dependency.Root<native_dependency.Token>>());
  });

  for (final (owner, hidden, visible) in [
    ('Callback', 'dep.Root<Token Function()>', 'dep.Root<dep.Token Function()>'),
    ('Parameter', 'dep.Root<void Function(Token)>', 'dep.Root<void Function(dep.Token)>'),
    ('RecordValue', 'dep.Root<({Token value})>', 'dep.Root<({dep.Token value})>'),
  ]) {
    test('$owner resolves every structural component in its own scope', () {
      type(owner).should().notBeAssignableTo(hidden).check(project).assertNoFindings();
      type(owner).should().beAssignableTo(visible).check(project).assertNoFindings();
      type(owner).should().notExtend(hidden, resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
      type(owner).should().extend(visible, resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    });
  }

  for (final query in ['RootAlias<int, String>', 'Root<int, String>', 'Object<int>', 'dynamic<int>', 'void<int>']) {
    test('rejects malformed generic target $query', () {
      type('Direct').should().notBeAssignableTo(query).check(project).assertNoFindings();
      type('Direct').should().notExtend(query).check(project).assertNoFindings();
      Heimdall.fields().that().haveName('nested').should().notHaveDeclaredFieldTypeAssignableTo(query).check(project).assertNoFindings();
    });
  }

  test('a setter in a barrel does not hide a reexported type from its getter namespace', () {
    type('SetterConsumer').should().extend('dep.Root<dep.Token>').check(project).assertNoFindings();
  });

  test('alias cycles inside records and generic arguments cannot establish compatibility', () {
    final invalid = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/type_resolution/invalid');
    Heimdall.fields().that().haveName('record').should().notHaveDeclaredFieldTypeAssignableTo('Object').check(invalid).assertNoFindings();
    Heimdall.classes().that().haveTypeName('Alternative').should().notBeAssignableTo('RecursiveArgument<int>').check(invalid).assertNoFindings();
  });
}
