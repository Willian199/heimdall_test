import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/type_name_review');
  final families =
      <
        ({
          String kind,
          HeimdallRule<HeimdallMember> Function(MemberShouldBuilder, String) require,
          MemberPredicateBuilder Function(MemberPredicateBuilder, String) select,
        })
      >[
        (
          kind: 'Field',
          require: (b, query) => b.haveDeclaredFieldTypeName(query),
          select: (b, query) => b.haveDeclaredFieldTypeName(query),
        ),
        (
          kind: 'Return',
          require: (b, query) => b.haveReturnType(query),
          select: (b, query) => b.haveReturnType(query),
        ),
        (
          kind: 'Parameter',
          require: (b, query) => b.receiveParameterTypeName(query),
          select: (b, query) => b.receiveParameterTypeName(query),
        ),
      ];

  test('review fixtures parse', () {
    Heimdall.code().shouldParse().check(project).assertNoFindings();
  });

  for (final family in families) {
    for (final (prefix, query, matches) in [
      ('spaced', ' State < Map < String , Tipo > > ', true),
      ('spaced', 'State< Map<String,Tipo?> >?', true),
      ('spaced', 'State<Map<String,Tipo!>>?', false),
      ('spaced', 'State<Map<String,Outro>>', false),
      ('callback', 'State<void Function(Tipo)>', true),
      ('callback', 'State<void Function(Tipo?)>?', true),
      ('callback', 'State<void Function(Tipo!)>?', false),
      ('callback', 'State<void Function(Outro)>', false),
      ('wrapped', 'State<(void Function(Tipo),)>', true),
      ('wrapped', 'State<(void Function(Tipo?),)>?', true),
      ('wrapped', 'State<(void Function(Tipo!),)>?', false),
      ('wrapped', 'State<(void Function(Outro),)>', false),
    ]) {
      test('${family.kind}: $query', () {
        final name = '$prefix${family.kind}';
        final checked = family.require(Heimdall.members().that().haveName(name).should(), query).check(project);
        expect(checked.checkedCount, 1);
        expect(checked.hasFindings, !matches);
        final selected = family.select(Heimdall.members().that().haveName(name).and(), query).should().haveName(name).allowEmpty().check(project);
        expect(selected.checkedCount, matches ? 1 : 0);
        selected.assertNoFindings();
      });
    }
  }

  test('whitespace normalization preserves record field names and token boundaries', () {
    final field = Heimdall.fields().that().haveName('recordField');
    field.should().haveDeclaredFieldTypeName('State<({ int value })>').check(project).assertNoFindings();
    field.should().haveDeclaredFieldTypeName('State<({ int! value })>!').check(project).assertNoFindings();
    field.should().notHaveDeclaredFieldTypeName('State<({ int? value })>').check(project).assertNoFindings();
    field.should().notHaveDeclaredFieldTypeName('  ').check(project).assertNoFindings();
    field.should().notHaveDeclaredFieldTypeName('State<({intvalue})>').check(project).assertNoFindings();
  });

  test('type signatures alone are not executable parameters', () {
    final signatures = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/cubit_parameters');
    Heimdall.noFiles().that().haveName('signatures_only.dart').should().receiveParameterTypeName('Cubit').check(signatures).assertNoFindings();
    Heimdall.noClasses().that().haveTypeName('SignaturesOnly').should().receiveParameterTypeName('Cubit').check(signatures).assertNoFindings();
    Heimdall.noMembers()
        .that()
        .areDeclaredInClassesThat(HeimdallPredicate('declared in SignaturesOnly', (item, _) => item.name == 'SignaturesOnly'))
        .should()
        .receiveParameterTypeName('Cubit')
        .check(signatures)
        .assertNoFindings();
  });
}
