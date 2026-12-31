import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  final project = const HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions.none()).importPath(
    'test/importer_fixtures/basic_project',
  );
  final file = project.fileByRelativePath('lib/src/domain/user.dart')!;

  test('path exclusion alternatives retain the actual relative path in every scope', () {
    final patterns = [file.relativePath, '**'];
    final reports = [
      Heimdall.classes().that().haveTypeName('User').should().resideOutsideOfAtLeastOnePath(patterns).check(project),
      Heimdall.files().that().resideInPath(file.relativePath).should().resideOutsideOfAtLeastOnePath(patterns).check(project),
      Heimdall.fields().that().haveName('id').should().resideOutsideOfAtLeastOnePath(patterns).check(project),
    ];
    for (final report in reports) {
      final finding = report.findings.single;
      expect(finding.message, contains('(actual: ${file.relativePath})'));
      expect(finding.message, isNot(contains(file.absolutePath)));
      expect(finding.alternatives, hasLength(2));
    }
  });

  test('regex path alternatives show readable patterns and the actual relative path', () {
    final report = Heimdall.classes()
        .that()
        .haveTypeName('User')
        .should()
        .resideInAnyPathMatching([
          RegExp('^data/'),
          RegExp('^repositories/'),
        ])
        .check(project);
    final finding = report.findings.single;
    expect(finding.message, 'User should reside in any path matching ^data/, ^repositories/ (actual: ${file.relativePath})');
    expect(finding.alternatives, hasLength(2));
  });

  test('source alternatives include all expected snippets without expanding findings', () {
    final report = Heimdall.files().that().resideInPath(file.relativePath).should().containAnySource(['missingA', 'missingB']).check(project);
    expect(report.findings.single.message, 'should contain any source snippet "missingA", "missingB"');
    expect(report.findings.single.alternatives.map((a) => a.findings.single.message), ['does not contain missingA', 'does not contain missingB']);
  });

  test('constructor alternatives retain the requested owner class', () {
    final finding = Heimdall.files()
        .that()
        .resideInPath(file.relativePath)
        .should()
        .declareAnyConstructor(
          ['alpha', 'beta'],
          className: 'MissingOwner',
        )
        .check(project)
        .findings
        .single;
    expect(finding.message, 'should declare any constructor alpha, beta in MissingOwner');
    expect(finding.alternatives, hasLength(2));
    for (final alternative in finding.alternatives) {
      expect(alternative.description, endsWith(' in MissingOwner'));
      expect(alternative.findings.single.message, endsWith(' in MissingOwner'));
    }
  });

  const names = ['MissingA', 'MissingB'];
  final patterns = names.map(RegExp.new).toList();

  test('annotation alternative summaries and details use the infinitive after should', () {
    final rules = [
      Heimdall.fields().that().haveName('id').should().beAnnotatedWithTypeNameEndingWithAnyOf(names),
      Heimdall.fields().that().haveName('id').should().beAnnotatedWithTypeNameStartingWithAnyOf(names),
      Heimdall.fields().that().haveName('id').should().beAnnotatedWithTypeNameMatchingAnyOf(patterns),
    ];
    for (final rule in rules) {
      final finding = rule.check(project).findings.single;
      expect(finding.message, startsWith('User.id should be annotated with type name '));
      for (final alternative in finding.alternatives) {
        expect(alternative.description, startsWith('be annotated with type name '));
        expect(alternative.findings.single.message, startsWith('User.id should be annotated with type name '));
      }
    }
  });

  test('member kind alternatives show kind names without enum implementation names', () {
    final finding = Heimdall.fields()
        .that()
        .haveName('id')
        .should()
        .beOfAnyKind([MemberKind.method, MemberKind.constructor])
        .check(project)
        .findings
        .single;
    expect(finding.message, 'User.id should be of kind method or constructor');
    expect(finding.alternatives.map((alternative) => alternative.description), ['be of kind method', 'be of kind constructor']);
  });

  test('file constructor alternatives distinguish class names from constructor names', () {
    final rules = {
      'const': Heimdall.files().that().resideInPath(file.relativePath).should().declareAnyConstConstructor(names),
      'factory': Heimdall.files().that().resideInPath(file.relativePath).should().declareAnyFactoryConstructor(names),
    };
    for (final entry in rules.entries) {
      final finding = entry.value.check(project).findings.single;
      expect(finding.message, 'should declare a ${entry.key} constructor in any of MissingA, MissingB');
      expect(finding.alternatives.map((alternative) => alternative.description), [
        for (final name in names) 'declare ${entry.key} constructor in $name',
      ]);
      expect(finding.alternatives.map((alternative) => alternative.findings.single.message), [
        for (final name in names) 'does not declare a ${entry.key} constructor in $name',
      ]);
    }
  });

  test('type relationship summaries identify the relationship being checked', () {
    final rules = {
      'implement type name starting with any of': Heimdall.classes().that().haveTypeName('User').should().implementTypeNameStartingWithAnyOf(names),
      'apply any mixin': Heimdall.classes().that().haveTypeName('User').should().applyMixinAnyOf(names),
      'apply a mixin with type name starting with any of': Heimdall.classes()
          .that()
          .haveTypeName('User')
          .should()
          .applyMixinTypeNameStartingWithAnyOf(names),
      'apply a mixin with type name ending with any of': Heimdall.classes()
          .that()
          .haveTypeName('User')
          .should()
          .applyMixinTypeNameEndingWithAnyOf(names),
    };
    for (final entry in rules.entries) {
      final suffix = entry.key.contains('type name') ? ' (as written)' : '';
      expect(entry.value.check(project).findings.single.message, 'User should ${entry.key} MissingA, MissingB$suffix');
    }
  });

  test('regex summaries are readable and retain matching flags in every scope', () {
    final regexes = [RegExp('MissingA'), RegExp('MissingB', caseSensitive: false)];
    final rules = [
      Heimdall.classes().that().haveTypeName('User').should().haveTypeNameMatchingAnyOf(regexes),
      Heimdall.classes().that().haveTypeName('User').should().resideInAnyPathMatching(regexes),
      Heimdall.fields().that().haveName('id').should().haveNameMatchingAnyOf(regexes),
      Heimdall.files().that().resideInPath(file.relativePath).should().haveNameMatchingAnyOf(regexes),
    ];
    for (final rule in rules) {
      final finding = rule.check(project).findings.single;
      expect(finding.message, contains('MissingA, MissingB (flags: i)'));
      expect(finding.message, isNot(contains('RegExp:')));
      expect(finding.alternatives.last.description, contains('MissingB (flags: i)'));
    }
  });

  test('regex alternative messages preserve each matching option', () {
    final regexes = [
      RegExp('Missing'),
      RegExp('Missing', multiLine: true),
      RegExp('Missing', dotAll: true),
      RegExp('Missing', unicode: true),
      RegExp('Missing', caseSensitive: false, multiLine: true, dotAll: true, unicode: true),
    ];
    final report = Heimdall.classes().that().haveTypeName('User').should().haveTypeNameMatchingAnyOf(regexes).check(project);
    final finding = report.findings.single;
    expect(finding.message, contains('Missing, Missing (flags: m), Missing (flags: s), Missing (flags: u), Missing (flags: imsu)'));
    expect(finding.alternatives.map((alternative) => alternative.description).toSet(), hasLength(5));
    expect(
      () => report.assertNoFindings(verbose: true),
      throwsA(
        isA<StateError>().having((error) => error.message, 'rendered message', allOf(contains('Missing (flags: imsu)'), isNot(contains('RegExp:')))),
      ),
    );
  });

  final ownerRules = <String, HeimdallRule<HeimdallMember> Function(MemberShouldBuilder)>{
    'matching': (builder) => builder.beDeclaredInClassesMatchingAnyOf([
      for (final name in names) HeimdallPredicate('have name $name', (owner, _) => owner.name == name),
    ]),
    'assignable': (builder) => builder.beDeclaredInClassesAssignableToAnyOf(names),
    'assignable suffix': (builder) => builder.beDeclaredInClassesAssignableToTypeNameEndingWithAnyOf(names),
    'assignable prefix': (builder) => builder.beDeclaredInClassesAssignableToTypeNameStartingWithAnyOf(names),
    'assignable regex': (builder) => builder.beDeclaredInClassesAssignableToTypeNameMatchingAnyOf(patterns),
    'extends': (builder) => builder.beDeclaredInClassesThatExtendAnyOf(names),
    'extends suffix': (builder) => builder.beDeclaredInClassesThatExtendTypeNameEndingWithAnyOf(names),
    'extends prefix': (builder) => builder.beDeclaredInClassesThatExtendTypeNameStartingWithAnyOf(names),
    'extends regex': (builder) => builder.beDeclaredInClassesThatExtendTypeNameMatchingAnyOf(patterns),
    'implements': (builder) => builder.beDeclaredInClassesThatImplementAnyOf(names),
    'implements suffix': (builder) => builder.beDeclaredInClassesThatImplementTypeNameEndingWithAnyOf(names),
    'implements prefix': (builder) => builder.beDeclaredInClassesThatImplementTypeNameStartingWithAnyOf(names),
    'implements regex': (builder) => builder.beDeclaredInClassesThatImplementTypeNameMatchingAnyOf(patterns),
    'mixin': (builder) => builder.beDeclaredInClassesThatApplyMixinAnyOf(names),
    'mixin suffix': (builder) => builder.beDeclaredInClassesThatApplyMixinTypeNameEndingWithAnyOf(names),
    'mixin prefix': (builder) => builder.beDeclaredInClassesThatApplyMixinTypeNameStartingWithAnyOf(names),
    'mixin regex': (builder) => builder.beDeclaredInClassesThatApplyMixinTypeNameMatchingAnyOf(patterns),
  };
  for (final entry in ownerRules.entries) {
    test('owner alternatives explain that the requirement applies to the declaring class (${entry.key})', () {
      final finding = entry.value(Heimdall.fields().that().haveName('id').should()).check(project).findings.single;
      expect(finding.message, startsWith('User.id should be declared in classes that '));
      for (final name in names) {
        expect(finding.message, contains(name));
      }
      expect(finding.alternatives, hasLength(2));
    });
  }
}
