import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  test('nenhuma classe ou membro da biblioteca recebe Cubit por parametro', () {
    final project = const HeimdallFileImporter(useCache: false).importPath();
    Heimdall.noClasses().should().receiveParameterTypeName('Cubit').check(project).assertNoFindings();
    Heimdall.noMembers().should().receiveParameterTypeName('Cubit').check(project).assertNoFindings();
  });

  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/cubit_class_members');
  const cases = [
    (owner: 'Plain', member: 'accept'),
    (owner: 'Nullable', member: 'accept'),
    (owner: 'Generic', member: 'accept'),
    (owner: 'NullableGeneric', member: 'accept'),
    (owner: 'FieldFormal', member: 'new'),
    (owner: 'SuperFormal', member: 'new'),
    (owner: 'LiteralNull', member: 'accept'),
    (owner: 'Prefixed', member: 'accept'),
  ];

  MemberPredicateBuilder member(String owner, String name) => Heimdall.members()
      .that()
      .areDeclaredInClassesThat(HeimdallPredicate('declared in $owner', (item, _) => item.name == owner))
      .and()
      .haveName(name);

  test('fixtures parse', () {
    Heimdall.code().shouldParse().check(project).assertNoFindings();
  });

  for (final entry in cases) {
    test('${entry.owner} e ${entry.member} acusam Cubit sem depender de nullable ou genericos', () {
      final classes = Heimdall.noClasses().that().haveTypeName(entry.owner).should().receiveParameterTypeName('Cubit').check(project);
      expect(classes.checkedCount, 1);
      expect(classes.findings, hasLength(1));
      expect(classes.assertNoFindings, throwsStateError);
      final members = member(entry.owner, entry.member).should().notReceiveParameterTypeName('Cubit').check(project);
      expect(members.checkedCount, 1);
      expect(members.findings, hasLength(1));
      expect(members.assertNoFindings, throwsStateError);
    });
  }

  test('as proibicoes globais acusam exatamente as classes e membros esperados', () {
    final classes = Heimdall.noClasses().should().receiveParameterTypeName('Cubit').check(project);
    final members = Heimdall.noMembers().should().receiveParameterTypeName('Cubit').check(project);
    expect(classes.findings, hasLength(cases.length));
    expect(members.findings, hasLength(cases.length));
    for (final finding in [...classes.findings, ...members.findings]) {
      expect(finding.filePath, isNotNull);
      expect(finding.line, isNotNull);
      expect(finding.column, isNotNull);
    }
  });

  test('uma classe segura nao herda violacoes de outra classe no mesmo arquivo', () {
    Heimdall.noClasses().that().haveTypeName('Safe').should().receiveParameterTypeName('Cubit').check(project).assertNoFindings();
    Heimdall.noMembers()
        .that()
        .areDeclaredInClassesThat(HeimdallPredicate('declared in Safe', (item, _) => item.name == 'Safe'))
        .should()
        .receiveParameterTypeName('Cubit')
        .check(project)
        .assertNoFindings();
  });

  test('class e member respeitam a opcao de nullability em todos os niveis', () {
    final classes = Heimdall.classes().that().haveTypeName('NullableGeneric');
    classes.should().receiveParameterTypeName('Cubit<List<int>>').check(project).assertNoFindings();
    classes.should().notReceiveParameterTypeName('Cubit<List<int>>', strictNullability: true).check(project).assertNoFindings();
    classes.should().receiveParameterTypeName('Cubit<List<int?>?>?', strictNullability: true).check(project).assertNoFindings();
    member('NullableGeneric', 'accept').should().receiveParameterTypeName('Cubit<List<int>>').check(project).assertNoFindings();
    member(
      'NullableGeneric',
      'accept',
    ).should().notReceiveParameterTypeName('Cubit<List<int>>', strictNullability: true).check(project).assertNoFindings();
    member(
      'NullableGeneric',
      'accept',
    ).should().receiveParameterTypeName('Cubit<List<int?>?>?', strictNullability: true).check(project).assertNoFindings();
  });

  test('Null literal continua distinto dos demais argumentos genericos', () {
    Heimdall.classes().that().haveTypeName('LiteralNull').should().notReceiveParameterTypeName('Cubit<int?>').check(project).assertNoFindings();
    member('LiteralNull', 'accept').should().notReceiveParameterTypeName('Cubit<int?>').check(project).assertNoFindings();
  });

  test('class e member usam a mesma comparacao nas variantes de listas', () {
    final classes = Heimdall.classes().that().haveTypeName('NullableGeneric');
    classes.should().receiveParameterTypeNameAnyOf(['Missing', 'Cubit<List<int>>']).check(project).assertNoFindings();
    classes.should().receiveParameterTypeNameAllOf(['Cubit', 'Cubit<List<int>>']).check(project).assertNoFindings();
    classes.should().receiveParameterTypeNameNoneOf(['Missing', 'Cubit<List<String>>']).check(project).assertNoFindings();
    member('NullableGeneric', 'accept').should().receiveParameterTypeNameAnyOf(['Missing', 'Cubit<List<int>>']).check(project).assertNoFindings();
    member('NullableGeneric', 'accept').should().receiveParameterTypeNameAllOf(['Cubit', 'Cubit<List<int>>']).check(project).assertNoFindings();
    member('NullableGeneric', 'accept').should().receiveParameterTypeNameNoneOf(['Missing', 'Cubit<List<String>>']).check(project).assertNoFindings();
    for (final select in [
      (ClassPredicateBuilder b) => b.receiveParameterTypeNameAnyOf(['Missing', 'Cubit<List<int>>']),
      (ClassPredicateBuilder b) => b.receiveParameterTypeNameAllOf(['Cubit', 'Cubit<List<int>>']),
      (ClassPredicateBuilder b) => b.receiveParameterTypeNameNoneOf(['Missing', 'Cubit<List<String>>']),
    ]) {
      final report = select(
        Heimdall.classes().that().haveTypeName('NullableGeneric').and(),
      ).should().receiveParameterTypeName('Cubit').check(project);
      expect(report.checkedCount, 1);
      report.assertNoFindings();
    }
  });
}
