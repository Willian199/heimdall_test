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

  test('direct class compatibility includes self and immediate parents only', () {
    final report = type('CounterCubit')
        .and()
        .areAssignableTo('Cubit<int>', resolution: _direct, fromPackage: 'bloc')
        .should()
        .beAssignableTo('CounterCubit', resolution: _direct)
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
        .beDeclaredInClassesAssignableTo('MixedCubit', resolution: _direct)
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
        .haveDeclaredFieldTypeName('Stamp', resolution: _direct, fromPackage: _reference)
        .and()
        .haveDeclaredFieldTypeAssignableTo('ref.Stamp', resolution: _direct, fromPackage: _reference)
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
        .haveDeclaredFieldTypeName('Stamp', resolution: _direct)
        .check(enabled)
        .assertNoFindings();
    method('createInferred')
        .and()
        .areDeclaredInClassesAssignableTo('CubitConsumer')
        .should()
        .notHaveReturnTypeAssignableTo('MixedCubit', resolution: _text)
        .and()
        .haveReturnType('MixedCubit', resolution: _direct)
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
        .notReceiveParameterTypeName('Seal', resolution: _direct)
        .and()
        .notHaveReturnType('Seal', resolution: _direct)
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
        .notBeAnnotatedWith('Seal', resolution: _direct)
        .and()
        .beAnnotatedWithTypeNameEndingWith('Seal', resolution: _hierarchy, fromPackage: _reference)
        .and()
        .referenceType('Seal', resolution: _hierarchy, fromPackage: _reference)
        .and()
        .notReferenceType('Seal', resolution: _direct)
        .and()
        .dependOnClassesWithTypeName('Seal', resolution: _hierarchy, fromPackage: _reference)
        .and()
        .notDependOnClassesWithTypeName('Seal', resolution: _direct)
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
        .notBeDeclaredInExtensions('Seal', resolution: _direct)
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
        .notCallStaticMethod('Seal', 'create', resolution: _direct)
        .and()
        .notCallConstructor('Stamp', resolution: _direct)
        .check(enabled)
        .assertNoFindings();
    method('makeStamp')
        .should()
        .callConstructor('Seal', resolution: _hierarchy, fromPackage: _reference)
        .and()
        .notCallConstructor('Seal', resolution: _direct)
        .and()
        .callConstructor('Stamp', resolution: _direct)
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
    ).should().callConstructor('Stamp', resolution: _text).and().notCallConstructor('Stamp', resolution: _direct).check(offline).assertNoFindings();
    method('copyStamp')
        .should()
        .callStaticMethod('Stamp', 'create', resolution: _text)
        .and()
        .notCallStaticMethod('Stamp', 'create', resolution: _direct)
        .check(offline)
        .assertNoFindings();
  });

  test('resolved calls recognize stored constructor references without changing the written spelling', () {
    final calls = const HeimdallFileImporter(useCache: false).importPath('test/constructor_tearoff_call_fixtures/lib');
    method(
      'throughTearOff',
    ).should().callConstructor('Product', resolution: _direct).and().notCallConstructor('Product', resolution: _text).check(calls).assertNoFindings();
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
