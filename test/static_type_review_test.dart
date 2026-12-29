import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

import 'code_fixtures/static_type_review/cases.dart' as native;

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/static_type_review');
  MemberPredicateBuilder field(String name) => Heimdall.fields().that().haveName(name);

  test('fixtures compile with the expected function and generic types', () {
    expect(native.legacy, isA<void Function(void Function(int))>());
    expect(native.Fields().shadowedGeneric, isA<String>());
    expect(native.Fields().aliasMember, isA<int>());
    expect(native.Fields().inferredLocalTearOff, isA<int Function()>());
    expect(native.Fields().forwardBounds, isA<native.ForwardBounds<num, num>>());
    expect(native.Combined().load, isA<num Function()>());
    expect(native.Combined().accept, isA<void Function(num)>());
  });

  for (final (name, expected) in [
    ('aliasMember', 'int'),
    ('shadowedGeneric', 'String'),
    ('dynamicCall', 'dynamic'),
    ('callbackParameter', 'int'),
    ('decimal', 'double'),
    ('conditionalCollection', 'List<int>'),
    ('siblings', 'Root'),
    ('forwardBounds', 'ForwardBounds<num, num>'),
  ]) {
    test('$name retains its static type $expected', () {
      field(name).should().haveDeclaredFieldTypeName(expected, strictNullability: true).check(project).assertNoFindings();
    });
  }

  test('inferred local function tear-offs retain their return type', () {
    field('inferredLocalTearOff').should().haveDeclaredFieldTypeAssignableTo('int Function()').check(project).assertNoFindings();
  });

  test('legacy callback parameters retain the same signature as modern syntax', () {
    for (final name in ['legacy', 'modern']) {
      Heimdall.files().that().haveName('cases.dart').should().receiveParameterTypeName('Function').check(project).assertNoFindings();
      Heimdall.methods().that().haveName(name).should().receiveParameterAssignableTo('void Function(int)').check(project).assertNoFindings();
    }
  });

  test('constant annotation prefixes resolve in their original library', () {
    final selected = Heimdall.classes().that().haveTypeName('FromConstant');
    selected.should().beAnnotatedWith('first.Mark<first.Token>').check(project).assertNoFindings();
    selected.should().beAnnotatedWith('mark').check(project).assertNoFindings();
    selected.should().notBeAnnotatedWith('other.Mark<other.Token>').check(project).assertNoFindings();
  });

  test('await does not unwrap a project class that is named Future', () {
    field('awaited').should().haveDeclaredFieldTypeAssignableTo('async.Future<Future<int>>').check(project).assertNoFindings();
  });

  test('await preserves nullable futures and unwraps Future implementations', () {
    field('nullableAwait').should().haveDeclaredFieldTypeAssignableTo('async.Future<int?>').check(project).assertNoFindings();
    field('nullableAwait').should().notHaveDeclaredFieldTypeAssignableTo('async.Future<int!>').check(project).assertNoFindings();
    field('subtypeAwait').should().haveDeclaredFieldTypeAssignableTo('async.Future<int>').check(project).assertNoFindings();
  });

  test('implicit signatures combine all implemented interfaces', () {
    Heimdall.methods()
        .that()
        .haveName('load')
        .and()
        .areDeclaredInClassesThat(
          HeimdallPredicate('Combined', (item, _) => item.name == 'Combined'),
        )
        .should()
        .haveReturnType('num')
        .check(project)
        .assertNoFindings();
    Heimdall.methods()
        .that()
        .haveName('accept')
        .and()
        .areDeclaredInClassesThat(
          HeimdallPredicate('Combined', (item, _) => item.name == 'Combined'),
        )
        .should()
        .receiveParameterTypeName('num')
        .check(project)
        .assertNoFindings();
  });

  test('external constants follow private imports without reexporting them', () {
    const root = 'test/importer_fixtures/reference_readers/consumer/review_values';
    final permitted = HeimdallFileImporter(
      useCache: false,
      referenceOptions: ReferenceImportOptions(packages: ['review_reference']),
    ).importPath(root);
    final rule = Heimdall.classes().that().haveTypeName('ExternalAnnotation').should().beAnnotatedWith('ReviewMark');
    rule.check(permitted).assertNoFindings();
    expect(Heimdall.fields().should().haveDeclaredFieldTypeName('ReviewMark').check(permitted).findings, hasLength(1));
    final limited = HeimdallFileImporter(
      useCache: false,
      referenceOptions: ReferenceImportOptions(packageLibraries: ['package:review_reference/review_bridge.dart']),
    ).importPath(root);
    expect(rule.check(limited).findings, hasLength(1));
  });
}
