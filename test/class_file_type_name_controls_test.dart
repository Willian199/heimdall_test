import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/class_file_type_names');

  test('prefixed named annotations preserve generic arguments and nullability markers', () {
    final subject = Heimdall.classes().that().haveTypeName('PrefixedAnnotatedSubject');
    subject.should().beAnnotatedWith('model.Mark').check(project).assertNoFindings();
    subject.should().beAnnotatedWith('model.Mark<List<model.Tipo>>').check(project).assertNoFindings();
    subject.should().beAnnotatedWith('model.Mark<List<model.Tipo?>>').check(project).assertNoFindings();
    subject.should().notBeAnnotatedWith('model.Mark<List<model.Tipo!>>').check(project).assertNoFindings();
    subject.should().notBeAnnotatedWith('model.Mark<List<model.Outro>>').check(project).assertNoFindings();
  });

  test('type references retain the literal Null type', () {
    final subject = Heimdall.classes().that().haveTypeName('LiteralNullSubject');
    subject.should().referenceType('State<Null>').check(project).assertNoFindings();
    subject.should().notReferenceType('State<model.Tipo?>').check(project).assertNoFindings();
  });

  test('constructor queries preserve names, arguments and value shadowing', () {
    final file = Heimdall.files().that().haveName('calls.dart');
    file.should().callConstructorWithArguments('model.State').check(project).assertNoFindings();
    file.should().callConstructorWithArguments('model.State!').check(project).assertNoFindings();
    file.should().notCallConstructorWithArguments('model.State?').check(project).assertNoFindings();
    file.should().callConstructorWithArguments('State<List<model.Tipo?>>').check(project).assertNoFindings();
    for (final mode in TypeResolution.values) {
      final report = Heimdall.methods()
          .that()
          .haveName('make')
          .should()
          .callConstructor('State', resolution: mode)
          .and()
          .callConstructorWithArguments('State<List<model.Tipo?>>', resolution: mode)
          .and()
          .notCallConstructorWithArguments('State<List<model.Tipo!>>', resolution: mode)
          .check(project);
      expect(report.checkedCount, 1);
      report.assertNoFindings();
    }
    file.should().notCallConstructorWithArguments('State<List<model.Outro>>').check(project).assertNoFindings();
    file
        .should()
        .callConstructorWithArguments('State<List<model.Tipo>>', constructorName: 'named', namedArguments: {'id': '1'})
        .check(project)
        .assertNoFindings();
    file
        .should()
        .notCallConstructorWithArguments('State<List<model.Tipo>>', constructorName: 'named', namedArguments: {'id': '3'})
        .check(project)
        .assertNoFindings();
    Heimdall.files()
        .that()
        .haveName('shadow_calls.dart')
        .should()
        .notCallConstructorWithArguments('State<List<Tipo>>')
        .check(project)
        .assertNoFindings();
  });
}
