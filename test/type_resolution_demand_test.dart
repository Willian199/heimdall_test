import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

const _root = 'test/code_fixtures/type_resolution';
const _external = 'type_reference';
const TypeResolution _hierarchy = TypeResolution.hierarchy;

void main() {
  HeimdallProject load() => HeimdallFileImporter(
    useCache: false,
    referenceOptions: ReferenceImportOptions(
      packages: ['bloc', _external],
      packageConfigPath: '$_root/external/app/.dart_tool/package_config.json',
    ),
  ).importPath('$_root/demand');

  ClassShouldBuilder type(String name) => Heimdall.classes().that().haveTypeName(name).should();
  MemberShouldBuilder field(String name) => Heimdall.fields().that().haveName(name).should();
  MemberShouldBuilder method(String name) => Heimdall.methods().that().haveName(name).should();

  final rules = {
    'alias': type('AliasCubit').beAssignableTo('BlocBase', fromPackage: 'bloc'),
    'alias pattern': type('AliasCubit').beAssignableToTypeNameEndingWith('Base', fromPackage: 'bloc'),
    'record': type('RecordCubit').implement('Cubit', resolution: _hierarchy, fromPackage: 'bloc'),
    'callback': type('CallbackCubit').implement('Cubit', resolution: _hierarchy, fromPackage: 'bloc'),
    'mixin': type('Mixed').applyMixin('Inferred'),
    'mixin alias': type('Mixed').applyMixin('AnyInferred', resolution: _hierarchy),
    'mixin ancestor': type('Mixed').beAssignableTo('Contract'),
    'wrong target package': type('Unrelated').notBeAssignableTo('BlocBase', fromPackage: _external),
    'wrong interface package': type('Unrelated').notImplement('Cubit', fromPackage: _external),
    'field': field('state').haveDeclaredFieldTypeAssignableTo('BlocBase', fromPackage: 'bloc'),
    'return': method('convert').haveReturnTypeAssignableTo('BlocBase', fromPackage: 'bloc'),
    'parameter': type('Signatures').receiveParameterAssignableTo('BlocBase', fromPackage: 'bloc'),
    'parameter name': method('accept').receiveParameterTypeName('VersionBase', resolution: _hierarchy, fromPackage: 'bloc'),
    'member parameter': method('convert').receiveParameterAssignableTo('BlocBase', fromPackage: 'bloc'),
    'annotation': type('Annotated').beAnnotatedWith('Change', fromPackage: 'bloc'),
    'constructor': method('create').callConstructor('Change', fromPackage: 'bloc'),
    'static call': method('invoke').callStaticMethod('BlocBase', 'consume', resolution: _hierarchy, fromPackage: 'bloc'),
    'named constructor': method('construct').notCallStaticMethod('BlocBase', 'consume', resolution: _hierarchy, fromPackage: 'bloc'),
    'extension': Heimdall.files().should().declareExtensionOn('VersionBase', resolution: _hierarchy, fromPackage: 'bloc'),
    'extension member': method('marker').notBeDeclaredInExtensions('VersionBase', fromPackage: 'bloc'),
    'reference': type('AliasCubit').referenceType('Cubit', resolution: _hierarchy, fromPackage: 'bloc'),
    'dependency': type('Dependencies').dependOnClassesWithTypeName('Cubit', fromPackage: 'bloc'),
    'ancestor dependency': type('Dependencies').dependOnClassesWithTypeName('BlocBase', resolution: _hierarchy, fromPackage: 'bloc'),
    'fixed return': field('fixedResult').haveDeclaredFieldTypeAssignableTo('BlocBase', fromPackage: 'bloc'),
    'independent return': field('independentResult').haveDeclaredFieldTypeAssignableTo('BlocBase', fromPackage: 'bloc'),
    'explicit call': field('explicitResult').haveDeclaredFieldTypeAssignableTo('BlocBase', fromPackage: 'bloc'),
    'inferred call': field('inferredResult').haveDeclaredFieldTypeAssignableTo('int'),
    'independent type parameters': field('selectedResult').haveDeclaredFieldTypeAssignableTo('int'),
    'unrelated bound': field('boundedResult').haveDeclaredFieldTypeAssignableTo('int'),
    'dependent bound': field('boundResult').haveDeclaredFieldTypeAssignableTo('int'),
    'contextual callback': field('mappedResult').haveDeclaredFieldTypeAssignableTo('int'),
    'shadowed function binder': field('shadowedResult').haveDeclaredFieldTypeAssignableTo('Function'),
    'nested record inference': field('fromBoxResult').haveDeclaredFieldTypeAssignableTo('int'),
  };

  for (final entry in rules.entries) {
    test('${entry.key} leaves unrelated package files unread', () {
      final project = load();
      final report = entry.value.check(project);
      expect(report.checkedCount, greaterThan(0));
      report.assertNoFindings();
      expect(project.externalPackages[_external]!.files, isEmpty);
    });
  }

  test('explicit queries still resolve the argument in its defining scope', () {
    final project = load();
    type('AliasCubit').beAssignableTo('BlocBase<ref.VersionType>', fromPackage: 'bloc').check(project).assertNoFindings();
    expect(project.externalPackages[_external]!.files, isNotEmpty);
    type('Mixed').applyMixin('Inferred<ref.VersionType>').check(project).assertNoFindings();
    field('actualResult').haveDeclaredFieldTypeAssignableTo('ref.VersionRoot', fromPackage: _external).check(project).assertNoFindings();
    type('Dependencies').dependOnClassesWithTypeName('VersionType', fromPackage: _external).check(project).assertNoFindings();
  });

  test('inverted parameter rules retain each matching location', () {
    final project = load();
    final report = Heimdall.noClasses()
        .that()
        .haveTypeName('Signatures')
        .should()
        .receiveParameterAssignableTo('BlocBase', fromPackage: 'bloc')
        .check(project);
    expect(report.findings.map((finding) => finding.line).toSet(), hasLength(2));
    expect(project.externalPackages[_external]!.files, isEmpty);
  });
}
