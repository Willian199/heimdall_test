import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/nullable_type_names');
  final families =
      <
        ({
          String kind,
          MemberPredicateBuilder Function(String, {bool strictNullability}) Function(MemberPredicateBuilder) select,
          HeimdallRule<HeimdallMember> Function(String, {bool strictNullability}) Function(MemberShouldBuilder) require,
        })
      >[
        (kind: 'Field', select: (b) => b.haveDeclaredFieldTypeName, require: (b) => b.haveDeclaredFieldTypeName),
        (kind: 'Return', select: (b) => b.haveReturnType, require: (b) => b.haveReturnType),
        (kind: 'Parameter', select: (b) => b.receiveParameterTypeName, require: (b) => b.receiveParameterTypeName),
      ];

  for (final family in families) {
    void check(String name, String type, {bool strictNullability = false, bool matches = true}) {
      final predicate = family.select(Heimdall.members().that().haveName(name).and());
      final selected = predicate(type, strictNullability: strictNullability).should().haveName(name).allowEmpty().check(project);
      expect(selected.checkedCount, matches ? 1 : 0);
      selected.assertNoFindings();
      final condition = family.require(Heimdall.members().that().haveName(name).should());
      final report = condition(type, strictNullability: strictNullability).check(project);
      expect(report.checkedCount, 1);
      expect(report.hasFindings, !matches);
    }

    test('${family.kind}: nullable query matches both annotations by default', () {
      check('required${family.kind}', 'String?');
      check('nullable${family.kind}', 'String?');
      check('required${family.kind}', 'String?', strictNullability: true, matches: false);
      check('nullable${family.kind}', 'String?', strictNullability: true);
    });

    for (final (prefix, type, otherType) in [
      ('nested', 'List<String?>', 'List<String>'),
      ('record', '(String?, int)', '(String, int)'),
      ('callback', 'Function', 'String'),
    ]) {
      test('${family.kind}: $prefix ignores nested nullability only when requested', () {
        final name = '$prefix${family.kind}';
        check(name, type);
        check(name, '$type?');
        check(name, type, strictNullability: true, matches: false);
        check(name, '$type?', strictNullability: true);
        check(name, otherType, matches: prefix != 'callback');
        check(name, '$otherType?', matches: prefix != 'callback');
        check(name, '$otherType?', strictNullability: true, matches: false);
      });
    }
  }

  test('unannotated fields are inferred while member kinds remain distinct', () {
    Heimdall.fields().that().haveName('inferredField').should().haveDeclaredFieldTypeName('String').check(project).assertNoFindings();
    Heimdall.methods().that().haveName('inferredReturn').should().notHaveReturnType('String').check(project).assertNoFindings();
    Heimdall.methods().that().haveName('untypedParameter').should().notReceiveParameterTypeName('String').check(project).assertNoFindings();
    Heimdall.fields().that().haveName('nullableField').should().notHaveReturnType('String').check(project).assertNoFindings();
    Heimdall.methods().that().haveName('nullableReturn').should().notHaveDeclaredFieldTypeName('String').check(project).assertNoFindings();
  });

  for (final owner in ['TypeNames', 'Child']) {
    test('constructor parameters of $owner retain inferred nullability', () {
      MemberPredicateBuilder constructor() => Heimdall.constructors().that().areDeclaredInClassesThat(
        HeimdallPredicate('declared in $owner', (item, _) => item.name == owner),
      );
      constructor().should().receiveParameterTypeName('String').check(project).assertNoFindings();
      constructor().should().receiveParameterTypeName('String?', strictNullability: true).check(project).assertNoFindings();
      expect(constructor().should().receiveParameterTypeName('String', strictNullability: true).check(project).hasFindings, isTrue);
      final selected = constructor().and().receiveParameterTypeName('String').should().receiveParameterTypeName('String?').check(project);
      expect(selected.checkedCount, 1);
      selected.assertNoFindings();
    });
  }

  for (final (field, method, target, matches) in [
    ('requiredA', 'requiredAParameter', 'A', true),
    ('requiredA', 'requiredAParameter', 'A?', false),
    ('requiredA', 'requiredAParameter', 'A!', true),
    ('nullableA', 'nullableAParameter', 'A?', true),
    ('nullableA', 'nullableAParameter', 'A', true),
    ('nullableA', 'nullableAParameter', 'A!', false),
  ]) {
    test('assignability of $field to $target respects its query marker', () {
      final fieldReport = Heimdall.fields().that().haveName(field).should().haveDeclaredFieldTypeAssignableTo(target).check(project);
      final parameterReport = Heimdall.methods().that().haveName(method).should().receiveParameterAssignableTo(target).check(project);
      expect(fieldReport.hasFindings, !matches);
      expect(parameterReport.hasFindings, !matches);
      final fields = Heimdall.fields()
          .that()
          .haveName(field)
          .and()
          .haveDeclaredFieldTypeAssignableTo(target)
          .should()
          .haveName(field)
          .allowEmpty()
          .check(project);
      final parameters = Heimdall.methods()
          .that()
          .haveName(method)
          .and()
          .receiveParameterAssignableTo(target)
          .should()
          .haveName(method)
          .allowEmpty()
          .check(project);
      expect(fields.checkedCount, matches ? 1 : 0);
      expect(parameters.checkedCount, matches ? 1 : 0);
      fields.assertNoFindings();
      parameters.assertNoFindings();
    });
  }
}
