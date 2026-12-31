import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/lookup/compilation_unit_member_extension.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:test/test.dart';

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/type_resolution/assertions');
  final scope = project.fileByRelativePath('scope.dart')!;
  final invalid = project.fileByRelativePath('invalid.dart')!;
  CompilationUnitMember node(String name) => invalid.members.singleWhere((model) => model.name == name).node;
  Iterable<String> ancestors(String name) =>
      StaticTypeHierarchy(project).supertypes(TypeUse.parse(text: name, source: node(name))).map((type) => type.text);

  test('ambiguous imports cannot resolve to whichever type came first', () {
    final origin = scope.members.last.node;
    expect(origin.declarationModelNamed(project, 'Duplicate'), isNull);
    expect(origin.visibleTypeReferenceDeclarations(project, importPrefix: null, name: 'Duplicate'), hasLength(2));
  });

  test('the local declaration shadows an imported alias', () {
    final origin = scope.members.last.node;
    expect(origin.declarationModelNamed(project, 'Shadow'), same(scope.members.first));
    expect(origin.canonicalTypeName('Shadow', project), 'Shadow');
  });

  test('static supertypes reuse inferred mixin arguments', () {
    expect(ancestors('Subject'), containsAll(['ByConstraint<Token>', 'Contract<Token>']));
  });

  test('on contributes to static supertypes without supplying a written extends clause', () {
    expect(ancestors('ByConstraint'), contains('Constraint<dynamic>'));
    Heimdall.classes()
        .that()
        .haveTypeName('ByConstraint')
        .should()
        .beAssignableTo('Constraint')
        .and()
        .notExtend('Constraint', resolution: TypeResolution.hierarchy)
        .check(project)
        .assertNoFindings();
  });

  test('an extension declaration cannot serve as the target of a relationship', () {
    Heimdall.classes().that().haveTypeName('InvalidExtension').should().notImplement('Helper').check(project).assertNoFindings();
  });

  test('extension inference stops expanding cycles without losing sibling branches', () {
    final extension = node('FindContract') as ExtensionDeclaration;
    bool applies(String value) => TypeAssignability.applicabilityFor(extension, node('Survivor'), value, project) != null;

    expect(applies('Spinning<int>'), isFalse);
    expect(applies('AliasCycle<int>'), isFalse);
    expect(applies('Survivor'), isTrue);
  });

  test('await stops expanding recursive implementations but flattens nested futures', () {
    String awaited(String value) => StaticTypeHierarchy(project).awaited(TypeUse.parse(text: value, source: node('AsyncCycle'))).text;
    expect(awaited('AsyncCycle<int>'), startsWith('AsyncCycle<'));
    expect(awaited('Future<Future<Token?>>'), 'Token?');
    expect(awaited('Future<F>'), 'Token');
    expect(awaited('W<W<Token>>'), 'Token');
  });

  test('a bare contract ignores unknown arguments but an explicit argument needs a resolved identity', () {
    Heimdall.classes()
        .that()
        .haveTypeName('BadBranch')
        .should()
        .implement('Contract')
        .and()
        .beAssignableTo('Contract')
        .and()
        .notImplement('Contract<Missing>')
        .and()
        .notBeAssignableTo('Contract<Missing>')
        .check(project)
        .assertNoFindings();
  });
}
