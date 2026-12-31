import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/relationships/heimdall_declaration_extension.dart';
import 'package:test/test.dart';

void main() {
  final project = const HeimdallFileImporter(
    useCache: false,
    referenceOptions: ReferenceImportOptions.none(),
  ).importPath('test/code_fixtures/hierarchy_traversal');
  final subject = project.typeDeclarations.singleWhere((item) => item.name == 'Subject');
  final method = subject.members.singleWhere((item) => item.name == 'read');

  test('each query expands a shared generic vertex once and checks each written alias', () {
    for (var pass = 0; pass < 2; pass++) {
      final visited = <String>[];
      final found = subject.isAssignableToTypeNamedWhere(project, (name) {
        visited.add(name);
        return false;
      });
      expect(found, isFalse);
      expect(visited.where((name) => name == 'Root<Token>'), hasLength(1));
      expect(visited, contains('SharedAlias<Token>'));
    }
    Heimdall.classes()
        .that()
        .haveTypeName('Subject')
        .should()
        .beAssignableTo('Root<Token>')
        .and()
        .notBeAssignableTo('Root<Subject>')
        .check(project)
        .assertNoFindings();
  });

  test('a nullable return keeps its marker through shared branches', () {
    final visited = <String>[];
    method.signatureTypeMatches(
      project,
      (name) {
        visited.add(name);
        return false;
      },
      field: false,
      resolution: TypeResolution.hierarchy,
    );
    expect(visited.where((name) => name == 'Root<Token>?'), hasLength(1));
    expect(visited, contains('SharedAlias<Token>?'));
  });

  test('sibling branches with distinct generic bindings remain independent', () {
    final invalid = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/type_resolution/invalid');
    final report = Heimdall.fields()
        .that()
        .haveName('divergent')
        .should()
        .haveDeclaredFieldTypeName('Root<String>', resolution: TypeResolution.hierarchy)
        .and()
        .haveDeclaredFieldTypeName('Root<int>', resolution: TypeResolution.hierarchy)
        .and()
        .notHaveDeclaredFieldTypeName('Root<bool>', resolution: TypeResolution.hierarchy)
        .and()
        .haveDeclaredFieldTypeAssignableTo('Root<String>')
        .and()
        .haveDeclaredFieldTypeAssignableTo('Root<int>')
        .check(invalid);
    expect(report.checkedCount, 1);
    report.assertNoFindings();
    Heimdall.classes()
        .that()
        .haveTypeName('Divergent')
        .should()
        .implementAllOf(['Root<String>', 'Root<int>'], resolution: TypeResolution.hierarchy)
        .check(invalid)
        .assertNoFindings();
  });
}
