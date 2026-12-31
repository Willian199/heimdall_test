import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/relationships/heimdall_declaration_extension.dart';
import 'package:test/test.dart';

const TypeResolution _direct = TypeResolution.direct;
const TypeResolution _hierarchy = TypeResolution.hierarchy;
const TypeResolution _textual = TypeResolution.textual;

void main() {
  final project = HeimdallFileImporter(
    useCache: false,
    referenceOptions: ReferenceImportOptions(
      packages: ['type_reference'],
      packageConfigPath: 'test/code_fixtures/type_resolution/external/app/.dart_tool/package_config.json',
    ),
  ).importPath('test/code_fixtures/mapper_resolution');

  ClassShouldBuilder type(String name) => Heimdall.classes().that().haveTypeName(name).should();
  MemberShouldBuilder method(String name) => Heimdall.methods().that().haveName(name).should();

  test('conditional branches keep both targets without accepting conflicting imports', () {
    expect(project.parseErrors, isEmpty);
    type('Consumer')
        .dependOnClassesWithTypeName('Service')
        .and()
        .dependOnClassesWithTypeName('PlatformBase', resolution: _hierarchy)
        .check(project)
        .assertNoFindings();
    final forbidden = type('Consumer').notDependOnClassesWithTypeName('Service', resolution: _hierarchy).check(project);
    expect(forbidden.findings, hasLength(1));
    type('Ambiguous').notDependOnClassesWithTypeName('Service').check(project).assertNoFindings();
  });

  test('conditional external branches retain the package of the matching ancestor', () {
    type('Consumer')
        .dependOnClassesWithTypeName('Stamp', fromPackage: 'type_reference')
        .and()
        .dependOnClassesWithTypeName('Seal', resolution: _hierarchy, fromPackage: 'type_reference')
        .and()
        .notDependOnClassesWithTypeName('Seal')
        .check(project)
        .assertNoFindings();
  });

  test('hierarchy expands each instantiation of an imported alias', () {
    type('Aliases')
        .dependOnClassesWithTypeName('Identity')
        .and()
        .notDependOnClassesWithTypeName('Other')
        .and()
        .notDependOnClassesWithTypeName('Leaf')
        .and()
        .dependOnClassesWithTypeName('Other', resolution: _hierarchy)
        .and()
        .dependOnClassesWithTypeName('Leaf', resolution: _hierarchy)
        .and()
        .dependOnClassesWithTypeName('Base', resolution: _hierarchy)
        .and()
        .notDependOnClassesWithTypeName('Base')
        .check(project)
        .assertNoFindings();
  });

  test('textual dependencies accept the written prefix and simple name only', () {
    type('Consumer')
        .dependOnClassesWithTypeName('p.Base', resolution: _textual)
        .and()
        .dependOnClassesWithTypeName('Base', resolution: _textual)
        .and()
        .notDependOnClassesWithTypeName('ref.Base', resolution: _textual)
        .check(project)
        .assertNoFindings();
  });

  test('a part reports the written use in its own file for an inherited import', () {
    final part = project.fileByRelativePath('piece.dart')!;
    for (final mode in TypeResolution.values) {
      final report = type('Piece').notDependOnClassesWithTypeName('Base', resolution: mode).check(project);
      final finding = report.findings.single;
      expect(finding.filePath, part.absolutePath);
      expect(finding.line, 4);
    }
  });

  test('part ownership and type indexes preserve canonical models and are read-only', () {
    final part = project.fileByRelativePath('piece.dart')!;
    final owner = project.fileByRelativePath('main.dart')!;
    expect(project.partOwners[part]!.single, same(owner));
    expect(project.partOwners[part]!.clear, throwsUnsupportedError);
    expect(project.partOwners.clear, throwsUnsupportedError);
    expect(owner.libraryTypeModelsNamed('Piece')!.single, same(part.members.single));
    expect(part.declaredTypesByName['Piece']!.clear, throwsUnsupportedError);
    expect(part.declaredTypesByName.clear, throwsUnsupportedError);
  });

  test('only hierarchy treats a value as assignable to a FutureOr union', () {
    method('leaf')
        .haveReturnTypeAssignableTo('Leaf', resolution: _direct)
        .and()
        .notHaveReturnTypeAssignableTo('FutureOr<Leaf>', resolution: _direct)
        .and()
        .notHaveReturnTypeAssignableTo('FutureOr<Base>', resolution: _direct)
        .and()
        .haveReturnTypeAssignableTo('FutureOr<Leaf>')
        .and()
        .haveReturnTypeAssignableTo('FutureOr<Base>')
        .check(project)
        .assertNoFindings();
    type('Leaf')
        .notBeAssignableTo('FutureOr<Base>', resolution: _direct)
        .and()
        .notBeAssignableTo('FutureOr<Mid>', resolution: _direct)
        .and()
        .beAssignableTo('FutureOr<Mid>')
        .check(project)
        .assertNoFindings();
  });

  test('parenthesized invocations distinguish methods from callable fields and getters', () {
    for (final mode in [_direct, _hierarchy]) {
      method('callbacks')
          .notCallStaticMethod('Factory', 'callback', resolution: mode)
          .and()
          .notCallStaticMethod('Factory', 'getter', resolution: mode)
          .and()
          .callStaticMethod('Factory', 'create', resolution: mode)
          .check(project)
          .assertNoFindings();
    }
  });

  test('direct comparisons of two FutureOr signatures keep the depth limit', () {
    method('future')
        .notHaveReturnTypeAssignableTo('FutureOr<Base>', resolution: _direct)
        .and()
        .haveReturnTypeAssignableTo('FutureOr<Base>')
        .check(project)
        .assertNoFindings();
  });

  test('mixin applications forward the generative constructors of the superclass', () {
    method('mixed').callConstructor('Mixed').check(project).assertNoFindings();
    method('named').callConstructor('Mixed').check(project).assertNoFindings();
    method('named').callConstructorWithArguments('Mixed', constructorName: 'named').check(project).assertNoFindings();
    method('named')
        .callConstructorWithArguments('Mixed', constructorName: 'named')
        .and()
        .callConstructor('Origin', resolution: _hierarchy)
        .check(project)
        .assertNoFindings();
    method('invalid').notCallConstructor('Mixed').check(project).assertNoFindings();
  });

  test('stored constructors retain their explicit type arguments', () {
    method('stored').callConstructorWithArguments('Box<Leaf>').and().notCallConstructorWithArguments('Box<Other>').check(project).assertNoFindings();
    method('stored').callConstructorWithArguments('Box<Leaf>').check(project).assertNoFindings();
  });

  test('equivalent nested arguments expand the shared parent once per traversal', () {
    final subject = project.typeDeclarations.singleWhere((item) => item.name == 'Subject');
    final visited = <String>[];
    subject.isAssignableToTypeNamedWhere(project, (name) {
      visited.add(name);
      return false;
    });
    expect(visited.where((name) => name == 'Root<Box<Leaf>>'), hasLength(1));
  });
}
