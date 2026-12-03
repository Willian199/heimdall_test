import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/type_name_review');
  final families =
      <
        ({
          String kind,
          HeimdallRule<HeimdallMember> Function(MemberShouldBuilder, String, bool) require,
          MemberPredicateBuilder Function(MemberPredicateBuilder, String, bool) select,
        })
      >[
        (
          kind: 'Field',
          require: (b, query, strict) => b.haveDeclaredFieldTypeName(query, strictNullability: strict),
          select: (b, query, strict) => b.haveDeclaredFieldTypeName(query, strictNullability: strict),
        ),
        (
          kind: 'Return',
          require: (b, query, strict) => b.haveReturnType(query, strictNullability: strict),
          select: (b, query, strict) => b.haveReturnType(query, strictNullability: strict),
        ),
        (
          kind: 'Parameter',
          require: (b, query, strict) => b.receiveParameterTypeName(query, strictNullability: strict),
          select: (b, query, strict) => b.receiveParameterTypeName(query, strictNullability: strict),
        ),
      ];

  test('review fixtures parse', () {
    Heimdall.code().shouldParse().check(project).assertNoFindings();
  });

  for (final family in families) {
    for (final (prefix, query, strict, matches) in [
      ('spaced', ' State < Map < String , Tipo > > ', false, true),
      ('spaced', 'State< Map<String,Tipo?> >?', true, true),
      ('spaced', 'State<Map<String,Tipo>>?', true, false),
      ('spaced', 'State<Map<String,Outro>>', false, false),
      ('callback', 'State<void Function(Tipo)>', false, true),
      ('callback', 'State<void Function(Tipo?)>?', true, true),
      ('callback', 'State<void Function(Tipo)>?', true, false),
      ('callback', 'State<void Function(Outro)>', false, false),
      ('wrapped', 'State<(void Function(Tipo),)>', false, true),
      ('wrapped', 'State<(void Function(Tipo?),)>?', true, true),
      ('wrapped', 'State<(void Function(Tipo),)>?', true, false),
      ('wrapped', 'State<(void Function(Outro),)>', false, false),
    ]) {
      test('${family.kind}: $query with strictNullability=$strict', () {
        final name = '$prefix${family.kind}';
        final checked = family.require(Heimdall.members().that().haveName(name).should(), query, strict).check(project);
        expect(checked.checkedCount, 1);
        expect(checked.hasFindings, !matches);
        final selected = family
            .select(Heimdall.members().that().haveName(name).and(), query, strict)
            .should()
            .haveName(name)
            .allowEmpty()
            .check(project);
        expect(selected.checkedCount, matches ? 1 : 0);
        selected.assertNoFindings();
      });
    }
  }

  test('whitespace normalization preserves record field names and token boundaries', () {
    final field = Heimdall.fields().that().haveName('recordField');
    field.should().haveDeclaredFieldTypeName('State<({ int value })>').check(project).assertNoFindings();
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
