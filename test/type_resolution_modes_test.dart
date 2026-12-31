import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:test/test.dart';

const TypeResolution _direct = TypeResolution.direct;
const TypeResolution _hierarchy = TypeResolution.hierarchy;
const TypeResolution _text = TypeResolution.textual;
const _reference = 'type_reference';
const _path = 'test/code_fixtures/type_resolution/external/app/lib';

void main() {
  final enabled = HeimdallFileImporter(
    useCache: false,
    referenceOptions: ReferenceImportOptions(packages: ['bloc', _reference]),
  ).importPath(_path);
  final offline = const HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions.none()).importPath(_path);

  ClassPredicateBuilder type(String name) => Heimdall.classes().that().haveTypeName(name);
  MemberPredicateBuilder method(String name) => Heimdall.methods().that().haveName(name);

  test('exact names resolve directly while name patterns use written syntax by default', () {
    MemberShouldBuilder aliasStamp() => Heimdall.fields().that().haveName('aliasStamp').should();
    aliasStamp()
        .haveDeclaredFieldTypeName('ExternalStamp')
        .and()
        .notHaveDeclaredFieldTypeName('Stamp')
        .and()
        .notHaveDeclaredFieldTypeName('Seal')
        .and()
        .haveDeclaredFieldTypeName('Stamp', resolution: _hierarchy)
        .check(enabled)
        .assertNoFindings();
    aliasStamp()
        .haveDeclaredFieldTypeNameStartingWith('External')
        .and()
        .notHaveDeclaredFieldTypeNameMatching(RegExp(r'^Stamp$'))
        .check(offline)
        .assertNoFindings();
    type(
      'MissingPackage',
    ).should().referenceType('Unavailable', resolution: _text).and().notReferenceType('Unavailable').check(offline).assertNoFindings();
    expect(() => type('Stamped').should().extendTypeNameEndingWith('Stamp', fromPackage: _reference), throwsArgumentError);
    expect(() => method('copyStamp').receiveParameterTypeNameMatching(RegExp('Stamp'), fromPackage: _reference), throwsArgumentError);
  });

  test('assignability defaults to hierarchy for exact names, patterns and member owners', () {
    final result = type('CounterCubit')
        .and()
        .areAssignableToTypeNameStartingWith('BlocBase', fromPackage: 'bloc')
        .should()
        .beAssignableTo('BlocBase')
        .and()
        .beAssignableToTypeNameEndingWithAnyOf(['BlocBase'], fromPackage: 'bloc')
        .check(enabled);
    expect(result.checkedCount, 1);
    result.assertNoFindings();
    method(
      'derivedMarker',
    ).should().beDeclaredInClassesAssignableToTypeNameMatching(RegExp('BlocBase'), fromPackage: 'bloc').check(enabled).assertNoFindings();
  });

  test('direct compatibility matches only the class itself while extend checks its immediate parent', () {
    final report = type('CounterCubit')
        .and()
        .areAssignableTo('CounterCubit', resolution: _direct)
        .should()
        .beAssignableTo('CounterCubit', resolution: _direct)
        .and()
        .extend('Cubit<int>', fromPackage: 'bloc')
        .and()
        .notBeAssignableTo('Cubit<int>', resolution: _direct, fromPackage: 'bloc')
        .and()
        .beAssignableTo('Cubit<int>', fromPackage: 'bloc')
        .and()
        .notBeAssignableTo('BlocBase', resolution: _direct)
        .and()
        .beAssignableTo('BlocBase<int>', fromPackage: 'bloc')
        .and()
        .notBeAssignableToTypeNameEndingWith('Base', resolution: _direct)
        .and()
        .haveTypeName('BlocBase', resolution: _hierarchy, fromPackage: 'bloc')
        .check(enabled);
    expect(report.checkedCount, 1);
    report.assertNoFindings();
    type('SameFileCubit').should().notBeAssignableTo('Cubit', resolution: _direct).check(enabled).assertNoFindings();
    method('derivedMarker')
        .should()
        .beDeclaredInClassesAssignableTo('DerivedCubit', resolution: _direct)
        .and()
        .notBeDeclaredInClassesAssignableTo('MixedCubit', resolution: _direct)
        .and()
        .beDeclaredInClassesAssignableTo('MixedCubit')
        .and()
        .notBeDeclaredInClassesAssignableToTypeNameStartingWith('Bloc', resolution: _direct)
        .and()
        .beDeclaredInClassesAssignableToAnyOf(['BlocBase'], fromPackage: 'bloc')
        .check(enabled)
        .assertNoFindings();
  });

  test('written parent syntax supports unresolved names, patterns and member owners offline', () {
    type('MissingPackage')
        .should()
        .beAssignableTo('Unavailable', resolution: _text)
        .and()
        .notBeAssignableTo('Unavailable', resolution: _direct)
        .and()
        .beAssignableToTypeNameMatching(RegExp('Unavailable'), resolution: _text)
        .and()
        .notBeAssignableToTypeNameMatching(RegExp('Object'), resolution: _text)
        .and()
        .dependOnClassesWithTypeName('Unavailable', resolution: _text)
        .check(offline)
        .assertNoFindings();
    method('directMarker').should().beDeclaredInClassesAssignableTo('Cubit<int>', resolution: _text).check(offline).assertNoFindings();
    type('CounterCubit').should().beAssignableToNoneOf(['Cubit<num>', 'BlocBase'], resolution: _text).check(offline).assertNoFindings();
    expect(offline.externalPackages, isEmpty);
  });

  test('written signatures exclude inferred declarations and preserve aliases', () {
    Heimdall.fields()
        .that()
        .haveName('aliasStamp')
        .should()
        .haveDeclaredFieldTypeAssignableTo('ExternalStamp', resolution: _text)
        .and()
        .notHaveDeclaredFieldTypeName('Stamp', resolution: _text)
        .and()
        .notHaveDeclaredFieldTypeName('Stamp', fromPackage: _reference)
        .and()
        .haveDeclaredFieldTypeName('Stamp', resolution: _hierarchy, fromPackage: _reference)
        .and()
        .haveDeclaredFieldTypeAssignableTo('ExternalStamp', resolution: _direct)
        .and()
        .notHaveDeclaredFieldTypeAssignableTo('ref.Stamp', resolution: _direct, fromPackage: _reference)
        .and()
        .haveDeclaredFieldTypeAssignableTo('ref.Stamp', fromPackage: _reference)
        .and()
        .notHaveDeclaredFieldTypeAssignableTo('ref.Seal', resolution: _direct)
        .and()
        .haveDeclaredFieldTypeNameEndingWith('Seal', resolution: _hierarchy, fromPackage: _reference)
        .check(enabled)
        .assertNoFindings();
    Heimdall.fields()
        .that()
        .haveName('localStamp')
        .should()
        .notHaveDeclaredFieldTypeName('Stamp', resolution: _text)
        .and()
        .notHaveDeclaredFieldTypeAssignableTo('Stamp', resolution: _text)
        .and()
        .haveDeclaredFieldTypeName('Stamp')
        .check(enabled)
        .assertNoFindings();
    method('createInferred')
        .and()
        .areDeclaredInClassesAssignableTo('CubitConsumer')
        .should()
        .notHaveReturnTypeAssignableTo('MixedCubit', resolution: _text)
        .and()
        .haveReturnType('MixedCubit')
        .and()
        .haveReturnTypeAssignableTo('BlocBase', fromPackage: 'bloc')
        .check(enabled)
        .assertNoFindings();
  });

  test('parameters and returns share name and compatibility modes', () {
    final report = method('copyStamp')
        .and()
        .receiveParameterAssignableTo('ref.Stamp', resolution: _text)
        .should()
        .receiveParameterTypeName('Seal', resolution: _hierarchy, fromPackage: _reference)
        .and()
        .notReceiveParameterTypeName('Seal')
        .and()
        .notHaveReturnType('Seal')
        .and()
        .haveReturnTypeNameMatching(RegExp('^Seal'), resolution: _hierarchy, fromPackage: _reference)
        .and()
        .haveReturnTypeAssignableTo('ref.Stamp', resolution: _text)
        .check(enabled);
    expect(report.checkedCount, 1);
    report.assertNoFindings();
    type('Stamped')
        .should()
        .receiveParameterAssignableTo('ref.Stamp', resolution: _text)
        .and()
        .receiveParameterTypeName('Seal', resolution: _hierarchy, fromPackage: _reference)
        .check(enabled)
        .assertNoFindings();
    Heimdall.files()
        .that()
        .haveName('origins.dart')
        .should()
        .receiveParameterAssignableTo('ref.Stamp', resolution: _text)
        .and()
        .notReceiveParameterAssignableTo('ref.Seal', resolution: _direct)
        .and()
        .receiveParameterAssignableTo('ref.Seal', fromPackage: _reference)
        .check(enabled)
        .assertNoFindings();
  });

  test('name markers preserve nullability when following an interface', () {
    final result = method('optionalStamp')
        .should()
        .haveReturnType('Seal?', resolution: _hierarchy, fromPackage: _reference)
        .and()
        .notHaveReturnType('Seal!', resolution: _hierarchy)
        .and()
        .receiveParameterTypeName('Seal?', resolution: _hierarchy, fromPackage: _reference)
        .and()
        .notReceiveParameterTypeName('Seal!', resolution: _hierarchy)
        .check(enabled);
    expect(result.checkedCount, 1);
    result.assertNoFindings();
  });

  test('annotation, reference, dependency and extension queries resolve the matched ancestor', () {
    type('Stamped')
        .should()
        .beAnnotatedWith('Stamp', resolution: _text)
        .and()
        .notBeAnnotatedWith('Seal')
        .and()
        .beAnnotatedWithTypeNameEndingWith('Seal', resolution: _hierarchy, fromPackage: _reference)
        .and()
        .referenceType('Seal', resolution: _hierarchy, fromPackage: _reference)
        .and()
        .notReferenceType('Seal')
        .and()
        .dependOnClassesWithTypeName('Seal', resolution: _hierarchy, fromPackage: _reference)
        .and()
        .notDependOnClassesWithTypeName('Seal')
        .check(enabled)
        .assertNoFindings();
    method('copyStamp')
        .should()
        .beAnnotatedWith('marker', resolution: _text)
        .and()
        .notBeAnnotatedWith('Stamp', resolution: _text)
        .and()
        .beAnnotatedWith('Seal', resolution: _hierarchy, fromPackage: _reference)
        .check(enabled)
        .assertNoFindings();
    method('stampMarker')
        .should()
        .beDeclaredInExtensions('Seal', resolution: _hierarchy, fromPackage: _reference)
        .and()
        .notBeDeclaredInExtensions('Seal')
        .check(enabled)
        .assertNoFindings();
    Heimdall.files()
        .that()
        .haveName('origins.dart')
        .should()
        .declareExtensionOn('Seal', resolution: _hierarchy, fromPackage: _reference)
        .and()
        .declareExtensionOn('ref.Stamp', resolution: _text)
        .check(enabled)
        .assertNoFindings();
  });

  test('calls check the actual constructor or method before comparing receiver ancestors', () {
    method('copyStamp')
        .should()
        .callStaticMethod('Seal', 'create', resolution: _hierarchy, fromPackage: _reference)
        .and()
        .notCallStaticMethod('Seal', 'create')
        .and()
        .notCallConstructor('Stamp')
        .check(enabled)
        .assertNoFindings();
    method('makeStamp')
        .should()
        .callConstructor('Seal', resolution: _hierarchy, fromPackage: _reference)
        .and()
        .notCallConstructor('Seal')
        .and()
        .callConstructor('Stamp')
        .and()
        .callConstructorWithArguments('Seal', resolution: _hierarchy, fromPackage: _reference)
        .check(enabled)
        .assertNoFindings();
    method('namedStamp')
        .should()
        .callConstructorWithArguments('Seal', constructorName: 'named', resolution: _hierarchy)
        .and()
        .notCallConstructorWithArguments('Seal', constructorName: 'other', resolution: _hierarchy)
        .check(enabled)
        .assertNoFindings();
    method(
      'makeStamp',
    ).should().callConstructor('Stamp', resolution: _text).and().notCallConstructor('Stamp').check(offline).assertNoFindings();
    method(
      'copyStamp',
    ).should().callStaticMethod('Stamp', 'create', resolution: _text).and().notCallStaticMethod('Stamp', 'create').check(offline).assertNoFindings();
  });

  test('direct references preserve an external typedef before and after its library is loaded', () {
    final project = HeimdallFileImporter(
      useCache: false,
      referenceOptions: ReferenceImportOptions(sdkLibraries: const [], packages: [_reference]),
    ).importPath(_path);
    final rule = type('ExternalLegacy').should().notReferenceType('Function').and().notReferenceType('Function', resolution: _text);
    expect(project.externalPackages[_reference]!.files, isEmpty);
    rule.check(project).assertNoFindings();
    expect(project.externalPackages[_reference]!.files, isEmpty);
    type('ExternalLegacy').should().referenceType('Function', resolution: _hierarchy).check(project).assertNoFindings();
    expect(project.externalPackages[_reference]!.files, isNotEmpty);
    type('ExternalLegacy').should().referenceType('ref.Legacy').check(project).assertNoFindings();
    rule.check(project).assertNoFindings();
  });

  test('resolved calls recognize stored constructor references without changing the written spelling', () {
    final calls = const HeimdallFileImporter(useCache: false).importPath('test/constructor_tearoff_call_fixtures/lib');
    method(
      'throughTearOff',
    ).should().callConstructor('Product').and().notCallConstructor('Product', resolution: _text).check(calls).assertNoFindings();
  });

  test('incompatible options fail at construction on both sides of the DSL', () {
    expect(() => classAssignableTo('Cubit', resolution: _text, fromPackage: 'bloc'), throwsArgumentError);
    expect(() => type('Stamped').should().beAssignableToAnyOf(['Stamp'], resolution: _text, fromPackage: _reference), throwsArgumentError);
    expect(() => Heimdall.fields().that().haveDeclaredFieldTypeName('Stamp', resolution: _text, fromPackage: _reference), throwsArgumentError);
    expect(() => method('copyStamp').should().haveReturnTypeAssignableTo('Stamp', resolution: _text, fromPackage: _reference), throwsArgumentError);
    expect(() => Heimdall.files().that().receiveParameterTypeName('Stamp', resolution: _text, fromPackage: _reference), throwsArgumentError);
    expect(() => method('makeStamp').should().callConstructor('Stamp', resolution: _text, fromPackage: _reference), throwsArgumentError);
  });
}
