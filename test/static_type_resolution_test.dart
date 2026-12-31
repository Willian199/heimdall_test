import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

import 'code_fixtures/static_type_resolution/cases.dart' as native;
import 'code_fixtures/static_type_resolution/types.dart' as types;
import 'support/memory_freeze_store.dart';

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/static_type_resolution');
  MemberPredicateBuilder field(String name) => Heimdall.fields().that().haveName(name);
  ClassPredicateBuilder type(String name) => Heimdall.classes().that().haveTypeName(name);

  test('the compiler and importer agree on the fixtures', () {
    Heimdall.code().shouldParse().check(project).assertNoFindings();
    final value = native.Fields(null);
    expect(value.inferredCubit, isA<types.ProductCubit>());
    expect(value.box, isA<types.Box<types.ProductCubit>>());
    expect(value.record, isA<(types.ProductCubit, {String label})>());
    expect(native.Inherited().load, isA<types.ProductCubit Function()>());
    expect(native.Inherited().accept, isA<void Function(types.ProductCubit)>());
  });

  test('a shared field AST produces distinct canonical members', () {
    final node = project.fields.firstWhere((field) => field.fields.variables.any((variable) => variable.name.lexeme == 'inferredCubit'));
    final members = project.membersOf(node).toList();
    expect(members.map((member) => member.name), ['inferredCubit', 'count']);
    expect(members.first.node, same(members.last.node));
    expect(members.first.variable, isNot(same(members.last.variable)));
    expect(members.first, same(project.memberOf(node, variable: node.fields.variables.first)));
    expect(() => project.memberOf(node), throwsArgumentError);
    expect(members.first.location.columnNumber, isNot(members.last.location.columnNumber));
    expect(members.first.executableExpressions.any((expression) => expression is IntegerLiteral), isFalse);
    field('_hidden').should().bePrivate().check(project).assertNoFindings();
    field('visible').should().bePublic().check(project).assertNoFindings();
  });

  for (final (name, expected) in [
    ('inferredCubit', 'ProductCubit!'),
    ('count', 'int!'),
    ('broad', 'Object!'),
    ('dynamicValue', 'dynamic!'),
    ('implicitDynamic', 'dynamic!'),
    ('fromCall', 'ProductCubit!'),
    ('fromGenericCall', 'ProductCubit!'),
    ('box', 'Box<ProductCubit!>!'),
    ('list', 'List<ProductCubit!>!'),
    ('map', 'Map<String!, ProductCubit!>!'),
    ('nullable', 'ProductCubit?'),
    ('record', '(ProductCubit!, {String! label})!'),
    ('callback', 'Function!'),
    ('callbackResult', 'ProductCubit!'),
    ('first', 'ProductCubit!'),
    ('future', 'Future<ProductCubit!>!'),
  ]) {
    test('field $name has static type $expected in both DSL sides', () {
      field(name).should().haveDeclaredFieldTypeName(expected).check(project).assertNoFindings();
      final selected = field(name).and().haveDeclaredFieldTypeName(expected).should().haveName(name).check(project);
      expect(selected.checkedCount, 1);
      selected.assertNoFindings();
    });
  }

  test('inference is used by name variants and nullability', () {
    field('inferredCubit').should().haveDeclaredFieldTypeNameEndingWith('Cubit', resolution: TypeResolution.direct).check(project).assertNoFindings();
    field(
      'inferredCubit',
    ).should().haveDeclaredFieldTypeNameStartingWith('Product', resolution: TypeResolution.direct).check(project).assertNoFindings();
    field(
      'inferredCubit',
    ).should().haveDeclaredFieldTypeNameMatching(RegExp('^ProductCubit'), resolution: TypeResolution.direct).check(project).assertNoFindings();
    field('nullable').should().beNullable().check(project).assertNoFindings();
    field('count').should().notBeNullable().check(project).assertNoFindings();
    field('recordValue').should().haveDeclaredFieldTypeName('ProductCubit').check(project).assertNoFindings();
    field('callback').should().haveDeclaredFieldTypeAssignableTo('ProductCubit Function(int)').check(project).assertNoFindings();
    field('optionalCallback').should().haveDeclaredFieldTypeAssignableTo('ProductCubit Function([int])').check(project).assertNoFindings();
    field(
      'namedCallback',
    ).should().haveDeclaredFieldTypeAssignableTo('ProductCubit Function({required int value})').check(project).assertNoFindings();
  });

  test('dynamic downcasts are allowed by default and optional on both DSL sides', () {
    for (final name in ['dynamicValue', 'implicitDynamic']) {
      field(name).should().haveDeclaredFieldTypeAssignableTo('ProductCubit').check(project).assertNoFindings();
      field(name).should().notHaveDeclaredFieldTypeAssignableTo('ProductCubit', allowDynamicDowncast: false).check(project).assertNoFindings();
      field(name)
          .and()
          .notHaveDeclaredFieldTypeAssignableTo('ProductCubit', allowDynamicDowncast: false)
          .should()
          .haveName(name)
          .check(project)
          .assertNoFindings();
      field(
        name,
      ).should().haveDeclaredFieldTypeAssignableToAnyOf(['dynamic', 'ProductCubit'], allowDynamicDowncast: false).check(project).assertNoFindings();
      field(
        name,
      ).should().haveDeclaredFieldTypeAssignableToAllOf(['dynamic', 'Object?'], allowDynamicDowncast: false).check(project).assertNoFindings();
      field(
        name,
      ).should().haveDeclaredFieldTypeAssignableToNoneOf(['ProductCubit', 'int'], allowDynamicDowncast: false).check(project).assertNoFindings();
    }
    field('broad').should().notHaveDeclaredFieldTypeAssignableTo('ProductCubit').check(project).assertNoFindings();
    final method = Heimdall.methods().that().haveName('receive');
    method.should().receiveParameterAssignableTo('ProductCubit').check(project).assertNoFindings();
    method.should().notReceiveParameterAssignableTo('ProductCubit', allowDynamicDowncast: false).check(project).assertNoFindings();
    method
        .and()
        .notReceiveParameterAssignableTo('ProductCubit', allowDynamicDowncast: false)
        .should()
        .haveName('receive')
        .check(project)
        .assertNoFindings();
    method.should().receiveParameterAssignableToAnyOf(['dynamic', 'ProductCubit'], allowDynamicDowncast: false).check(project).assertNoFindings();
    method.should().receiveParameterAssignableToAllOf(['dynamic', 'Object?'], allowDynamicDowncast: false).check(project).assertNoFindings();
    method.should().receiveParameterAssignableToNoneOf(['ProductCubit', 'int'], allowDynamicDowncast: false).check(project).assertNoFindings();
  });

  test('implicit and inherited signatures follow Dart static defaults', () {
    Heimdall.methods().that().haveName('omittedReturn').should().haveReturnType('dynamic').check(project).assertNoFindings();
    Heimdall.methods().that().haveName('load').should().haveReturnTypeEqualToAnyOf(['T', 'ProductCubit']).check(project).assertNoFindings();
    Heimdall.methods()
        .that()
        .haveName('accept')
        .and()
        .areDeclaredInClassesThat(HeimdallPredicate('Inherited', (item, _) => item.name == 'Inherited'))
        .should()
        .receiveParameterTypeName('ProductCubit')
        .check(project)
        .assertNoFindings();
    Heimdall.constructors()
        .that()
        .haveName('new')
        .and()
        .areDeclaredInClassesThat(HeimdallPredicate('Fields', (item, _) => item.name == 'Fields'))
        .should()
        .receiveParameterTypeName('dynamic')
        .check(project)
        .assertNoFindings();
    Heimdall.files().that().haveName('cases.dart').should().receiveParameterTypeName('dynamic').check(project).assertNoFindings();
  });

  test('relationship targets resolve visible prefixes for outer and argument types', () {
    type('Prefixed').should().notExtend('Cubit<State>').check(project).assertNoFindings();
    type('Prefixed').should().extend('types.Cubit<types.State>').check(project).assertNoFindings();
    type('Prefixed').should().notExtend('Cubit<OtherState>').check(project).assertNoFindings();
  });

  for (final name in ['PrefixedAnnotation', 'NamedAnnotation', 'ConstantAnnotation']) {
    test('$name resolves annotation spelling and type', () {
      type(name).should().beAnnotatedWith('Mark<int>').check(project).assertNoFindings();
      type(name).should().notBeAnnotatedWith('Mark<String>').check(project).assertNoFindings();
      type(name).and().areAnnotatedWith('Mark').should().haveTypeName(name).check(project).assertNoFindings();
    });
  }
  test('constants and member annotations share type resolution', () {
    type('ConstantAnnotation').should().beAnnotatedWith('types.forwardedMark').check(project).assertNoFindings();
    type('ConstantAnnotation').should().beAnnotatedWith('types.Mark<int>').check(project).assertNoFindings();
    type('StaticConstantAnnotation').should().beAnnotatedWith('Mark<String>').check(project).assertNoFindings();
    field('annotated').should().beAnnotatedWith('Mark<int>').check(project).assertNoFindings();
    Heimdall.methods().that().haveName('annotatedMethod').should().beAnnotatedWith('Mark<int>').check(project).assertNoFindings();
    type(
      'ConstantAnnotation',
    ).should().beAnnotatedWithTypeNameStartingWith('Mar', resolution: TypeResolution.direct).check(project).assertNoFindings();
    type(
      'ConstantAnnotation',
    ).should().beAnnotatedWithTypeNameMatching(RegExp('^Mark'), resolution: TypeResolution.direct).check(project).assertNoFindings();
    type(
      'ConstantAnnotation',
    ).should().beAnnotatedWithTypeNameEndingWith('Mark', resolution: TypeResolution.direct).check(project).assertNoFindings();
    field('annotated').should().beAnnotatedWithTypeNameStartingWith('Mar', resolution: TypeResolution.direct).check(project).assertNoFindings();
    field('annotated').should().beAnnotatedWithTypeNameMatching(RegExp('^Mark'), resolution: TypeResolution.direct).check(project).assertNoFindings();
  });

  test('package constants are resolved only when consultation is allowed', () {
    final rule = type('PackageAnnotation').should().beAnnotatedWith('Immutable');
    expect(rule.check(project).findings, hasLength(1));
    final permitted = HeimdallFileImporter(
      useCache: false,
      referenceOptions: ReferenceImportOptions(packages: ['meta']),
    ).importPath('test/code_fixtures/static_type_resolution');
    rule.check(permitted).assertNoFindings();
  });

  test('cycles and unavailable symbols stay unknown rather than dynamic', () {
    final unknown = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/static_type_unknown');
    final report = Heimdall.fields().should().haveDeclaredFieldTypeName('dynamic').check(unknown);
    expect(report.checkedCount, 3);
    expect(report.findings, hasLength(3));
    Heimdall.fields().should().notHaveDeclaredFieldTypeAssignableTo('Object?', allowDynamicDowncast: false).check(unknown).assertNoFindings();
  });

  for (final algorithm in [FreezeAlgorithm.structural, FreezeAlgorithm.tokens]) {
    test('$algorithm freeze does not include sibling field variables', () {
      final before = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/static_field_identity/before');
      final after = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/static_field_identity/after');
      final rule = Heimdall.fields()
          .that()
          .haveName('second')
          .should()
          .beStatic()
          .freeze(store: MemoryFreezeStore(), ruleId: 'sibling', algorithm: algorithm);
      expect(rule.check(before).findings, hasLength(1));
      rule.check(after).assertNoFindings();
    });
  }

  test('freeze preserves individual occurrences in a shared field declaration', () {
    final store = MemoryFreezeStore();
    final rule = Heimdall.fields()
        .that()
        .haveNameMatching(RegExp('^(inferredCubit|count)'))
        .should()
        .beStatic()
        .freeze(store: store, ruleId: 'individual-fields', algorithm: FreezeAlgorithm.structural);
    final initial = rule.check(project);
    expect(initial.findings, hasLength(2));
    expect(initial.findings.map((finding) => finding.column).toSet(), hasLength(2));
    rule.check(project).assertNoFindings();
  });
}
