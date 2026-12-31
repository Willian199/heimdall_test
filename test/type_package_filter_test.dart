import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:test/test.dart';

const _path = 'test/code_fixtures/type_resolution/external/app/lib';
const _app = 'type_resolution_app';
const _external = 'type_reference';

void main() {
  final project = HeimdallFileImporter(
    useCache: false,
    referenceOptions: ReferenceImportOptions(packages: ['bloc', _external]),
  ).importPath(_path);

  ClassPredicateBuilder type(String name) => Heimdall.classes().that().haveTypeName(name);
  MemberPredicateBuilder method(String name) => Heimdall.methods().that().haveName(name);

  test('assignability filters the matched ancestor through local classes, mixins and interfaces', () {
    final report = type('DerivedCubit')
        .and()
        .areAssignableTo('BlocBase', fromPackage: 'bloc')
        .should()
        .beAssignableToAllOf(['Cubit', 'BlocBase<int>'], fromPackage: 'bloc')
        .and()
        .beAssignableToNoneOf(['Cubit', 'BlocBase'], fromPackage: _app)
        .check(project);
    expect(report.checkedCount, 1);
    report.assertNoFindings();
    final owner = project.typeDeclarations.singleWhere((item) => item.name == 'DerivedCubit');
    expect(classAssignableTo('BlocBase', fromPackage: 'bloc').test(owner, project), isTrue);
    expect(classAssignableTo('BlocBase', fromPackage: _app).test(owner, project), isFalse);
    type('DerivedCubit').should().notBeAssignableTo('BlocBase<String>', fromPackage: 'bloc').check(project).assertNoFindings();
  });

  test('patterns check the declaration itself, ancestors and implicit SDK parents separately', () {
    final report = type('DerivedCubit')
        .and()
        .areAssignableToTypeNameStartingWithAnyOf(['Bloc', 'Missing'], fromPackage: 'bloc')
        .should()
        .beAssignableToTypeNameEndingWith('DerivedCubit', fromPackage: _app)
        .and()
        .notBeAssignableToTypeNameMatching(RegExp(r'^DerivedCubit$'), fromPackage: 'bloc')
        .and()
        .notBeAssignableToTypeNameEndingWith('Object', fromPackage: _app)
        .and()
        .notBeAssignableTo('Object', fromPackage: _app)
        .check(project);
    expect(report.checkedCount, 1);
    report.assertNoFindings();
    final members = method('derivedMarker')
        .and()
        .areDeclaredInClassesAssignableToAnyOf(['BlocBase'], fromPackage: 'bloc')
        .should()
        .beDeclaredInClassesAssignableToTypeNameMatchingAllOf([RegExp('BlocBase')], fromPackage: 'bloc')
        .and()
        .notBeDeclaredInClassesAssignableTo('Cubit', fromPackage: _app)
        .check(project);
    expect(members.checkedCount, 1);
    members.assertNoFindings();
  });

  test('visibility, prefixes, reexports and aliases preserve the original type identity', () {
    type('Homonym')
        .should()
        .beAssignableTo('ref.Bloc', fromPackage: 'bloc')
        .and()
        .notBeAssignableTo('ref.Bloc', fromPackage: _external)
        .and()
        .notBeAssignableTo('Bloc', fromPackage: 'bloc')
        .check(project)
        .assertNoFindings();
    type('ExternalAppliedAlias')
        .should()
        .beAssignableTo('BehaviorAlias', fromPackage: _external)
        .and()
        .notBeAssignableTo('BehaviorAlias', fromPackage: _app)
        .check(project)
        .assertNoFindings();
    type('PrefixedBloc')
        .should()
        .dependOnClassesWithTypeName('Bloc', fromPackage: 'bloc')
        .and()
        .notDependOnClassesWithTypeName('Bloc', fromPackage: _external)
        .check(project)
        .assertNoFindings();
  });

  test('signature assignability follows bounds, inferred types and field formals', () {
    method('acceptBound')
        .should()
        .receiveParameterAssignableTo('BlocBase<int>', fromPackage: 'bloc')
        .and()
        .notReceiveParameterAssignableTo('BlocBase', fromPackage: _app)
        .check(project)
        .assertNoFindings();
    method('createInferred')
        .and()
        .areDeclaredInClassesAssignableTo('CubitConsumer', fromPackage: _app)
        .should()
        .haveReturnTypeAssignableTo('BlocBase', fromPackage: 'bloc')
        .and()
        .notHaveReturnTypeAssignableTo('BlocBase', fromPackage: _app)
        .check(project)
        .assertNoFindings();
    method('createDerived')
        .should()
        .haveReturnTypeAssignableToAnyOf(['BlocBase'], fromPackage: 'bloc')
        .and()
        .notHaveReturnTypeAssignableTo('BlocBase', fromPackage: _app)
        .check(project)
        .assertNoFindings();
    Heimdall.fields()
        .that()
        .haveName('customCubit')
        .should()
        .haveDeclaredFieldTypeAssignableTo('Cubit', fromPackage: 'bloc')
        .and()
        .notHaveDeclaredFieldTypeAssignableTo('Cubit', fromPackage: _app)
        .check(project)
        .assertNoFindings();
    type('CubitConsumer').should().receiveParameterAssignableTo('BlocBase', fromPackage: 'bloc').check(project).assertNoFindings();
    Heimdall.files()
        .that()
        .haveName('entry.dart')
        .should()
        .receiveParameterAssignableTo('BlocBase', fromPackage: 'bloc')
        .and()
        .notReceiveParameterAssignableTo('BlocBase', fromPackage: _app)
        .check(project)
        .assertNoFindings();
  });

  test('checked downcasts require a resolved target in the requested package', () {
    method('createDynamic')
        .should()
        .haveReturnTypeAssignableTo('MixedCubit', fromPackage: _app)
        .and()
        .notHaveReturnTypeAssignableTo('MixedCubit', fromPackage: 'bloc')
        .and()
        .notHaveReturnTypeAssignableTo('MixedCubit', fromPackage: _app, allowDynamicDowncast: false)
        .and()
        .notHaveReturnTypeAssignableTo('BlocBase', fromPackage: 'bloc')
        .check(project)
        .assertNoFindings();
  });

  test('field, parameter and return name checks reject local homonyms', () {
    final fields = Heimdall.fields()
        .that()
        .haveDeclaredFieldTypeNameEndingWith('Stamp', resolution: TypeResolution.direct, fromPackage: _external)
        .should()
        .haveDeclaredFieldTypeNameEqualToAnyOf(['ref.Stamp', 'ExternalStamp'], fromPackage: _external)
        .and()
        .notHaveDeclaredFieldTypeNameEndingWith('Stamp', resolution: TypeResolution.direct, fromPackage: _app)
        .check(project);
    expect(fields.checkedCount, 1);
    fields.assertNoFindings();
    final expanded = Heimdall.fields()
        .that()
        .haveDeclaredFieldTypeNameEndingWith('Stamp', resolution: TypeResolution.hierarchy, fromPackage: _external)
        .should()
        .haveDeclaredFieldTypeName('Stamp', resolution: TypeResolution.hierarchy, fromPackage: _external)
        .check(project);
    expect(expanded.checkedCount, 2);
    expanded.assertNoFindings();
    Heimdall.fields()
        .that()
        .haveName('aliasStamp')
        .should()
        .haveDeclaredFieldTypeName('ExternalStamp', fromPackage: _app)
        .and()
        .notHaveDeclaredFieldTypeName('ExternalStamp', fromPackage: _external)
        .check(project)
        .assertNoFindings();
    final methods = Heimdall.methods()
        .that()
        .receiveParameterTypeName('Stamp', fromPackage: _external)
        .should()
        .haveReturnType('ref.Stamp', fromPackage: _external)
        .and()
        .notHaveReturnTypeNameMatching(RegExp('Stamp'), resolution: TypeResolution.direct, fromPackage: _app)
        .check(project);
    expect(methods.checkedCount, 2);
    methods.assertNoFindings();
    type('Stamped').should().receiveParameterTypeName('Stamp', fromPackage: _external).check(project).assertNoFindings();
    Heimdall.files()
        .that()
        .haveName('origins.dart')
        .should()
        .receiveParameterTypeName('Stamp', fromPackage: _external)
        .and()
        .declareExtensionOn('ref.Stamp', fromPackage: _external)
        .and()
        .notDeclareExtensionOn('ref.Stamp', fromPackage: _app)
        .check(project)
        .assertNoFindings();
  });

  test('member owners check the extended type in its original scope', () {
    final members = Heimdall.methods()
        .that()
        .areDeclaredInAnyExtensions(['ref.Stamp'], fromPackage: _external)
        .should()
        .haveName('stampMarker')
        .and()
        .notBeDeclaredInExtensions('ref.Stamp', fromPackage: _app)
        .check(project);
    expect(members.checkedCount, 1);
    members.assertNoFindings();
  });

  test('annotations, raw references and named dependencies use the same declaration', () {
    final report = Heimdall.classes()
        .that()
        .areAnnotatedWith('Stamp', fromPackage: _external)
        .should()
        .haveTypeName('Stamped', fromPackage: _app)
        .and()
        .notBeAnnotatedWithTypeNameEndingWith('Stamp', resolution: TypeResolution.direct, fromPackage: _app)
        .and()
        .referenceType('ref.Stamp', fromPackage: _external)
        .and()
        .notReferenceType('ref.Stamp', fromPackage: _app)
        .and()
        .dependOnClassesWithTypeNameMatching(RegExp(r'^Stamp$'), resolution: TypeResolution.direct, fromPackage: _external)
        .and()
        .notDependOnClassesWithTypeName('Stamp', fromPackage: _app)
        .check(project);
    expect(report.checkedCount, 1);
    report.assertNoFindings();
    method('copyStamp')
        .should()
        .beAnnotatedWith('marker', fromPackage: _external)
        .and()
        .notBeAnnotatedWithTypeNameMatching(RegExp('marker'), resolution: TypeResolution.direct, fromPackage: _app)
        .check(project)
        .assertNoFindings();
  });

  test('calls retain prefixes when checking the constructor or static receiver', () {
    method('copyStamp')
        .should()
        .callStaticMethod('Stamp', 'create', fromPackage: _external)
        .and()
        .notCallStaticMethod('Stamp', 'create', fromPackage: _app)
        .check(project)
        .assertNoFindings();
    method('makeStamp')
        .should()
        .callConstructor('Stamp', fromPackage: _external)
        .and()
        .notCallConstructorTypeNameMatching(RegExp('Stamp'), resolution: TypeResolution.direct, fromPackage: _app)
        .and()
        .callConstructorWithArguments('Stamp', fromPackage: _external)
        .check(project)
        .assertNoFindings();
    method('namedStamp')
        .should()
        .callConstructorTypeNameEndingWith('amp', resolution: TypeResolution.direct, fromPackage: _external)
        .and()
        .notCallConstructorWithArguments('Stamp', constructorName: 'named', fromPackage: _app)
        .check(project)
        .assertNoFindings();
    Heimdall.files()
        .that()
        .haveName('origins.dart')
        .should()
        .callStaticMethod('Stamp', 'create', fromPackage: _external)
        .and()
        .callConstructorWithArguments('Stamp', constructorName: 'named', fromPackage: _external)
        .check(project)
        .assertNoFindings();
  });

  test('a package filter cannot grant permission or rely on spelling alone', () {
    final offline = const HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions.none()).importPath(_path);
    type('Stamped')
        .should()
        .notBeAnnotatedWith('Stamp', fromPackage: _external)
        .and()
        .notReferenceType('ref.Stamp', fromPackage: _external)
        .and()
        .notDependOnClassesWithTypeName('Stamp', fromPackage: _external)
        .check(offline)
        .assertNoFindings();
    type('CounterCubit').should().notBeAssignableTo('Cubit', fromPackage: 'bloc').check(offline).assertNoFindings();
    method('makeStamp')
        .should()
        .notCallConstructorWithArguments('Stamp', fromPackage: _external)
        .and()
        .notHaveReturnType('ref.Stamp', fromPackage: _external)
        .check(offline)
        .assertNoFindings();
    expect(offline.externalPackages, isEmpty);
  });

  test('filters are validated when building rules and appear in findings', () {
    for (final package in ['', 'bad name', 'package:bloc/bloc.dart', 'dart:core']) {
      expect(() => Heimdall.classes().that().areAssignableTo('Cubit', fromPackage: package), throwsArgumentError);
      expect(() => method('copyStamp').should().haveReturnTypeAssignableToAnyOf(['Stamp'], fromPackage: package), throwsArgumentError);
      expect(() => Heimdall.files().should().callStaticMethod('Stamp', 'create', fromPackage: package), throwsArgumentError);
    }
    final report = type('CounterCubit').should().beAssignableTo('Cubit', fromPackage: 'other').check(project);
    expect(report.findings.single.message, contains('from package other'));
  });
}
