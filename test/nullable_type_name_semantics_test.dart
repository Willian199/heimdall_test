import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/nullable_type_names');
  final families =
      <
        ({
          String kind,
          MemberPredicateBuilder Function(String) Function(MemberPredicateBuilder) select,
          HeimdallRule<HeimdallMember> Function(String) Function(MemberShouldBuilder) require,
        })
      >[
        (kind: 'Field', select: (b) => b.haveDeclaredFieldTypeName, require: (b) => b.haveDeclaredFieldTypeName),
        (kind: 'Return', select: (b) => b.haveReturnType, require: (b) => b.haveReturnType),
        (kind: 'Parameter', select: (b) => b.receiveParameterTypeName, require: (b) => b.receiveParameterTypeName),
      ];

  for (final family in families) {
    void check(String name, String type, {bool matches = true}) {
      final predicate = family.select(Heimdall.members().that().haveName(name).and());
      final selected = predicate(type).should().haveName(name).allowEmpty().check(project);
      expect(selected.checkedCount, matches ? 1 : 0);
      selected.assertNoFindings();
      final condition = family.require(Heimdall.members().that().haveName(name).should());
      final report = condition(type).check(project);
      expect(report.checkedCount, 1);
      expect(report.hasFindings, !matches);
    }

    test('${family.kind} accepts independent nullability markers', () {
      for (final (prefix, nullable) in [('required', false), ('nullable', true)]) {
        final member = '$prefix${family.kind}';
        check(member, 'String');
        check(member, 'String?', matches: nullable);
        check(member, 'String!', matches: !nullable);
      }
    });

    for (final (prefix, type, otherType) in [
      ('nested', 'List<String?>', 'List<String!>'),
      ('record', '(String?, int!)', '(String!, int)'),
      ('callback', 'Function', 'String'),
    ]) {
      test('${family.kind} checks nested and outer markers independently on $prefix', () {
        final name = '$prefix${family.kind}';
        check(name, type);
        check(name, '$type?');
        check(name, '$type!', matches: false);
        check(name, otherType, matches: false);
        check(name, '$otherType?', matches: false);
      });
    }
  }

  test('patterns see the nullable suffix and use literal or regex syntax', () {
    final returns = Heimdall.methods().that().haveName('nullableReturn');
    returns.should().haveReturnTypeNameEndingWith('String?').check(project).assertNoFindings();
    returns.should().notHaveReturnTypeNameEndingWith('String').check(project).assertNoFindings();
    returns.should().haveReturnTypeNameMatching(RegExp(r'^String\?$')).check(project).assertNoFindings();
    returns.should().notHaveReturnTypeNameStartingWith('String!').check(project).assertNoFindings();
  });

  test('textual assignability applies markers to records and callbacks without inference', () {
    const written = TypeResolution.textual;
    Heimdall.fields()
        .that()
        .haveName('recordField')
        .should()
        .haveDeclaredFieldTypeAssignableTo('(String, int!)?', resolution: written)
        .and()
        .notHaveDeclaredFieldTypeAssignableTo('(String!, int)?', resolution: written)
        .check(project)
        .assertNoFindings();
    Heimdall.methods()
        .that()
        .haveName('callbackReturn')
        .should()
        .haveReturnTypeAssignableTo('void Function()', resolution: written)
        .and()
        .notHaveReturnTypeAssignableTo('void Function()!', resolution: written)
        .check(project)
        .assertNoFindings();
    Heimdall.methods()
        .that()
        .haveName('recordParameter')
        .should()
        .receiveParameterAssignableTo('(String?, int!)', resolution: written)
        .and()
        .notReceiveParameterAssignableTo('(String, int?)', resolution: written)
        .check(project)
        .assertNoFindings();
  });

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
      constructor().should().receiveParameterTypeName('String?').check(project).assertNoFindings();
      expect(constructor().should().receiveParameterTypeName('String!').check(project).hasFindings, isTrue);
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
