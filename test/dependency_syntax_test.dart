import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  late HeimdallProject project;
  const consumers = ['Literal', 'MapKey', 'Loop', 'CollectionLoop', 'PatternLoop', 'Explicit', 'Constant', 'Qualified', 'Example'];
  const unrelated = ['Shadow', 'Member', 'Local', 'Inherited'];
  final widget = HeimdallPredicate<HeimdallDeclaration>('are Widget', (item, _) => item.name == 'Widget');

  setUpAll(() {
    project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/dependency_syntax');
    expect(project.parseErrors, isEmpty);
  });

  for (final name in consumers) {
    test('$name references the imported class', () {
      Heimdall.classes().that().haveTypeName(name).should().dependOnClassesThat(widget).check(project).assertNoFindings();
    });
  }

  for (final name in unrelated) {
    test('$name uses a different value with the same name', () {
      Heimdall.classes().that().haveTypeName(name).should().notDependOnClassesThat(widget).check(project).assertNoFindings();
    });
  }

  test('three uses in one declaration produce one prohibited dependency', () {
    final report = Heimdall.classes().that().haveTypeName('Example').should().notDependOnClassesThat(widget).check(project);
    expect(report.checkedCount, 1);
    expect(report.findings, hasLength(1));
    final example = project.declarations.singleWhere((item) => item.name == 'Example');
    final edges = DeclarationDependencyProcessor.declarationDependenciesFrom(example, project);
    expect(edges.single.target.name, 'Widget');
    expect(edges.single.targetUri, '../data/widget.dart');
  });

  test('layers report each reference at the import that supplied the type', () {
    final report = Heimdall.layers()
        .layer('UI')
        .definedBy(['ui/**'])
        .layer('Data')
        .definedBy(['data/**'])
        .whereLayer('UI')
        .mayNotAccessAnyLayer()
        .asRule()
        .check(project);
    expect(
      report.findings.map((finding) => (finding.message.split(' ').first, finding.line)),
      unorderedEquals([for (final name in consumers) (name, name == 'CollectionLoop' || name == 'Qualified' ? 2 : 1)]),
    );
  });
}
