import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/member_fixtures/negated_descriptions');
  final pattern = RegExp('Logger');
  final classPredicate = HeimdallPredicate<HeimdallDeclaration>('are loggers', (item, _) => item.name == 'Logger');

  group('Negated member condition descriptions', () {
    final cases = <(String, HeimdallRule<HeimdallMember> Function(MemberShouldBuilder))>[
      ('access field logger', (b) => b.notAccessField('logger')),
      ('be annotated with Logger', (b) => b.notBeAnnotatedWith('Logger')),
      ('be annotated with type name ending with Logger', (b) => b.notBeAnnotatedWithTypeNameEndingWith('Logger')),
      ('be annotated with type name matching Logger', (b) => b.notBeAnnotatedWithTypeNameMatching(pattern)),
      ('be annotated with type name starting with Logger', (b) => b.notBeAnnotatedWithTypeNameStartingWith('Logger')),
      ('call constructor Logger', (b) => b.notCallConstructor('Logger')),
      ('call constructor type name ending with Logger', (b) => b.notCallConstructorTypeNameEndingWith('Logger')),
      ('call constructor type name matching Logger', (b) => b.notCallConstructorTypeNameMatching(pattern)),
      ('call constructor type name starting with Logger', (b) => b.notCallConstructorTypeNameStartingWith('Logger')),
      ('call method load', (b) => b.notCallMethod('load')),
      ('call method name ending with load', (b) => b.notCallMethodNameEndingWith('load')),
      ('call method name matching Logger', (b) => b.notCallMethodNameMatching(pattern)),
      ('call method name starting with load', (b) => b.notCallMethodNameStartingWith('load')),
      ('call static method Logger.load', (b) => b.notCallStaticMethod('Logger', 'load')),
      ('be declared in classes that are loggers', (b) => b.notBeDeclaredInClassesThat(classPredicate)),
      ('be declared in classes that are assignable to Logger', (b) => b.notBeDeclaredInClassesAssignableTo('Logger')),
      (
        'be declared in classes that are assignable to type name ending with Logger',
        (b) => b.notBeDeclaredInClassesAssignableToTypeNameEndingWith('Logger'),
      ),
      ('be declared in classes that assignable to type name matching Logger', (b) => b.notBeDeclaredInClassesAssignableToTypeNameMatching(pattern)),
      (
        'be declared in classes that assignable to type name starting with Logger',
        (b) => b.notBeDeclaredInClassesAssignableToTypeNameStartingWith('Logger'),
      ),
      ('be declared in classes that extend Logger', (b) => b.notBeDeclaredInClassesThatExtend('Logger')),
      ('be declared in classes that extend type name ending with Logger', (b) => b.notBeDeclaredInClassesThatExtendTypeNameEndingWith('Logger')),
      ('be declared in classes that extend type name matching Logger', (b) => b.notBeDeclaredInClassesThatExtendTypeNameMatching(pattern)),
      ('be declared in classes that extend type name starting with Logger', (b) => b.notBeDeclaredInClassesThatExtendTypeNameStartingWith('Logger')),
      ('be declared in classes that mixin Logger', (b) => b.notBeDeclaredInClassesThatApplyMixin('Logger')),
      ('be declared in classes that mixin type name ending with Logger', (b) => b.notBeDeclaredInClassesThatApplyMixinTypeNameEndingWith('Logger')),
      ('be declared in classes that mixin type name matching Logger', (b) => b.notBeDeclaredInClassesThatApplyMixinTypeNameMatching(pattern)),
      (
        'be declared in classes that mixin type name starting with Logger',
        (b) => b.notBeDeclaredInClassesThatApplyMixinTypeNameStartingWith('Logger'),
      ),
      ('be declared in classes that implement Logger', (b) => b.notBeDeclaredInClassesThatImplement('Logger')),
      (
        'be declared in classes that implement type name ending with Logger',
        (b) => b.notBeDeclaredInClassesThatImplementTypeNameEndingWith('Logger'),
      ),
      ('be declared in classes that implement type name matching Logger', (b) => b.notBeDeclaredInClassesThatImplementTypeNameMatching(pattern)),
      (
        'be declared in classes that implement type name starting with Logger',
        (b) => b.notBeDeclaredInClassesThatImplementTypeNameStartingWith('Logger'),
      ),
      ('be declared in extensions on Logger', (b) => b.notBeDeclaredInExtensions('Logger')),
      ('have declared type assignable to Logger', (b) => b.notHaveDeclaredFieldTypeAssignableTo('Logger')),
      ('have declared type name Logger', (b) => b.notHaveDeclaredFieldTypeName('Logger')),
      ('have declared type name ending with Logger', (b) => b.notHaveDeclaredFieldTypeNameEndingWith('Logger')),
      ('have declared type name matching $pattern', (b) => b.notHaveDeclaredFieldTypeNameMatching(pattern)),
      ('have declared type name starting with Logger', (b) => b.notHaveDeclaredFieldTypeNameStartingWith('Logger')),
      ('have name load', (b) => b.haveNameDifferentFrom('load')),
      ('have name ending with load', (b) => b.notHaveNameEndingWith('load')),
      ('have name matching Logger', (b) => b.notHaveNameMatching(pattern)),
      ('have name starting with load', (b) => b.notHaveNameStartingWith('load')),
      ('have optional named parameter logger', (b) => b.haveNoOptionalNamedParameter('logger')),
      ('have positional parameter logger', (b) => b.haveNoPositionalParameter('logger')),
      ('have required named parameter logger', (b) => b.haveNoRequiredNamedParameter('logger')),
      ('have required parameter logger', (b) => b.haveNoRequiredParameter('logger')),
      ('have raw return type Logger', (b) => b.notHaveReturnType('Logger')),
      ('have return type name ending with Logger', (b) => b.notHaveReturnTypeNameEndingWith('Logger')),
      ('have return type name matching Logger', (b) => b.notHaveReturnTypeNameMatching(pattern)),
      ('have return type name starting with Logger', (b) => b.notHaveReturnTypeNameStartingWith('Logger')),
      ('be method', (b) => b.notBeOfKind(MemberKind.method)),
      ('receive parameter assignable to Logger', (b) => b.notReceiveParameterAssignableTo('Logger')),
      ('receive parameter type name Logger', (b) => b.notReceiveParameterTypeName('Logger')),
      ('receive parameter type name ending with Logger', (b) => b.notReceiveParameterTypeNameEndingWith('Logger')),
      ('receive parameter type name matching $pattern', (b) => b.notReceiveParameterTypeNameMatching(pattern)),
      ('receive parameter type name starting with Logger', (b) => b.notReceiveParameterTypeNameStartingWith('Logger')),
    ];

    for (final (description, build) in cases) {
      test('not $description', () {
        final rule = build(Heimdall.members().should());
        expect(rule.condition.description, 'not $description');
        expect(rule.description, 'members should not $description');
        expect(rule.check(project).description, rule.description);
      });

      test('fluent not cancels not $description', () {
        final negative = build(Heimdall.members().should());
        final affirmative = build(Heimdall.members().should().not());
        expect(affirmative.condition.description, description);
        expect(affirmative.description, 'members should $description');
        final report = affirmative.check(project);
        expect(report.description, affirmative.description);
        for (final item in negative.selector(project)) {
          expect(affirmative.condition.evaluate(item, project).passed, !negative.condition.evaluate(item, project).passed);
        }
        for (final finding in report.findings) {
          expect(finding.message, 'should $description');
        }
      });
    }
  });

  group('Negated rule failure reports', () {
    final cases = [
      (
        Heimdall.members().should().notCallMethod('writeln'),
        'members should not call method writeln',
        'User.load must not call method writeln',
      ),
      (
        Heimdall.constructors().should().notReceiveParameterAssignableTo('Logger'),
        'constructors should not receive parameter assignable to Logger',
        'User.new must not receive parameter assignable to Logger',
      ),
      (
        Heimdall.fields().should().notHaveDeclaredFieldTypeAssignableTo('Logger'),
        'fields should not have declared type assignable to Logger',
        'User.logger must not have declared type assignable to Logger',
      ),
    ];

    for (final (rule, description, message) in cases) {
      test(description, () {
        final report = rule.check(project);
        expect(rule.description, description);
        expect(report.description, description);
        expect(report.findings, hasLength(1));
        expect(report.findings.single.message, message);
        expect(report.findings.single.filePath, endsWith('user.dart'));
        expect(report.findings.single.line, isPositive);
        expect(report.findings.single.column, isPositive);
        expect(
          report.assertNoFindings,
          throwsA(isA<StateError>().having((error) => error.message, 'message', contains('Heimdall saw rule breaches: $description'))),
        );
      });
    }
  });

  test('prohibitions still pass when the forbidden structure is absent', () {
    final report = Heimdall.methods().that().haveName('idle').should().notCallMethod('writeln').check(project);
    expect(report.checkedCount, 1);
    expect(report.findings, isEmpty);
    report.assertNoFindings();
  });

  test('positive member descriptions remain affirmative', () {
    expect(Heimdall.members().should().callMethod('writeln').description, 'members should call method writeln');
    expect(
      Heimdall.constructors().should().receiveParameterAssignableTo('Logger').description,
      'constructors should receive parameter assignable to Logger',
    );
    expect(
      Heimdall.fields().should().haveDeclaredFieldTypeAssignableTo('Logger').description,
      'fields should have declared type assignable to Logger',
    );
  });

  test('file and fluent class negations keep their descriptions', () {
    final fileRule = Heimdall.files().should().notImportUri('dart:io');
    expect(fileRule.description, 'files should not import dart:io');
    expect(fileRule.check(project).description, fileRule.description);
    final classRule = Heimdall.classes().should().not().haveTypeName('User');
    expect(classRule.description, 'classes should not (have type name User)');
    expect(classRule.check(project).description, classRule.description);
  });

  test('composed conditions retain each prohibition in the description', () {
    final andRule = Heimdall.members().should().notCallMethod('writeln').and().notCallConstructor('Logger');
    expect(andRule.description, 'members should (not call method writeln and not call constructor Logger)');
    expect(andRule.check(project).description, andRule.description);
    final orRule = Heimdall.members().should().notCallMethod('writeln').or().notCallConstructor('Logger');
    expect(orRule.description, 'members should (not call method writeln or not call constructor Logger)');
    expect(orRule.check(project).description, orRule.description);
  });

  test('fluent negation of a prohibition describes an affirmative requirement', () {
    final rule = Heimdall.methods().that().haveName('idle').should().not().notCallMethod('writeln');
    expect(rule.condition.description, 'call method writeln');
    expect(rule.description, 'methods that have name idle should call method writeln');
    final report = rule.check(project);
    expect(report.description, rule.description);
    expect(report.findings.single.message, 'should call method writeln');
    expect(
      report.assertNoFindings,
      throwsA(
        isA<StateError>().having((error) => error.message, 'message', allOf(contains(rule.description), isNot(contains('not not')))),
      ),
    );
  });

  test('fluent negation of a prohibition passes when the method is called', () {
    final report = Heimdall.methods().that().haveName('load').should().not().notCallMethod('writeln').check(project);
    expect(report.checkedCount, 1);
    report.assertNoFindings();
  });

  test('fluent predicate negation cancels an explicit prohibition', () {
    final rule = Heimdall.methods().that().not().notCallMethod('writeln').should().haveName('load');
    expect(rule.description, 'methods that call method writeln should have name load');
    final report = rule.check(project);
    expect(report.checkedCount, 1);
    report.assertNoFindings();
  });

  test('file and class double negations become affirmative', () {
    final fileRule = Heimdall.files().should().not().notImportUri('dart:io');
    expect(fileRule.description, 'files should import dart:io');
    fileRule.check(project).assertNoFindings();
    final classRule = Heimdall.classes().that().haveTypeName('User').should().not().haveTypeNameDifferentFrom('User');
    expect(classRule.condition.description, 'have type name User');
    classRule.check(project).assertNoFindings();
  });

  test('inverted rules do not report must not not', () {
    final report = Heimdall.noMethods().that().haveName('idle').should().notCallMethod('writeln').check(project);
    expect(report.checkedCount, 1);
    expect(report.findings.single.message, 'must call method writeln');
  });

  test('noneOf does not report should not not', () {
    final condition = Heimdall.methods().should().notCallMethod('writeln').condition;
    final report = Heimdall.methods().that().haveName('idle').should().satisfy(HeimdallCondition.noneOf([condition])).check(project);
    expect(report.checkedCount, 1);
    expect(report.findings.single.message, 'should call method writeln');
  });

  test('negating a compound prohibition preserves its logical grouping', () {
    final condition = Heimdall.methods().should().notCallMethod('writeln').and().notCallConstructor('Logger').condition;
    final rule = Heimdall.methods().that().haveName('idle').should().not().satisfy(condition);
    expect(rule.condition.description, 'not ((not call method writeln and not call constructor Logger))');
    expect(rule.check(project).findings, hasLength(1));
    Heimdall.methods().that().haveName('load').should().not().satisfy(condition).check(project).assertNoFindings();
  });

  test('double negation only changes the next condition in the fluent chain', () {
    final rule = Heimdall.methods().should().not().notCallMethod('writeln').and().notCallConstructor('Logger');
    expect(rule.condition.description, '(call method writeln and not call constructor Logger)');
    final report = rule.check(project);
    expect(report.checkedCount, 2);
    expect(report.findings.single.message, 'should call method writeln');
  });

  test('repeated reusable negations preserve the condition and predicate truth tables', () {
    final member = Heimdall.methods()
        .that()
        .haveName('load')
        .should()
        .callMethod('writeln')
        .selector(project)
        .firstWhere((item) => item.name == 'load');
    final original = Heimdall.methods().should().notCallMethod('writeln').condition;
    var condition = original;
    var predicate = HeimdallPredicate<HeimdallMember>(original.description, (item, project) => original.evaluate(item, project).passed);
    for (var inversions = 1; inversions <= 6; inversions++) {
      condition = condition.not();
      predicate = predicate.not();
      expect(condition.evaluate(member, project).passed, inversions.isOdd);
      expect(predicate.test(member, project), inversions.isOdd);
      expect(condition.description, isNot(contains('not not')));
      expect(predicate.description, isNot(contains('not not')));
      for (final finding in condition.check(member, project)) {
        expect(finding.message, isNot(contains('not not')));
      }
    }
  });

  test('literal source containing not not is preserved', () {
    final rule = Heimdall.files().should().not().notContainSource('not not');
    expect(rule.description, 'files should contain source "not not"');
    expect(rule.check(project).findings.single.message, 'should contain source "not not"');
  });
}
