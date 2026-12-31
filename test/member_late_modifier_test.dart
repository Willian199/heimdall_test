import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

import 'member_fixtures/declaration_modifiers/fields.dart' as native;

void main() {
  final project = const HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions.none()).importPath(
    'test/member_fixtures/declaration_modifiers',
  );
  final owner = project.declarations.single;
  const lateNames = {'deferred', 'initializedLate', 'once', 'initializedOnce', 'first', 'second', 'shared'};
  const lateFinalNames = {'once', 'initializedOnce', 'first', 'second'};
  const nonLateNames = {'mutable', 'inferred', 'finalValue', 'constant', 'nullable'};

  test('late metadata preserves independent final and const modifiers', () {
    expect(project.parseErrors, isEmpty);
    expect(native.FieldModifiers().initializedOnce, 1);
    for (final member in owner.members) {
      expect(member.isLate, lateNames.contains(member.name), reason: member.name);
      expect(member.node.isLate, member.isLate, reason: member.name);
      expect(member.isFinal, {...lateFinalNames, 'finalValue'}.contains(member.name), reason: member.name);
      expect(member.isConst, member.name == 'constant', reason: member.name);
    }
    final first = owner.members.singleWhere((member) => member.name == 'first');
    final second = owner.members.singleWhere((member) => member.name == 'second');
    expect(first.node, same(second.node));
    expect(first.variable!.initializer, isNull);
    expect(second.variable!.initializer, isNotNull);
    expect(first.isLate && first.isFinal && second.isLate && second.isFinal, isTrue);
  });

  test('late and not-late selectors match exact field sets and exclude executables', () {
    final lateRule = Heimdall.members().that().areLate().should().beLate();
    final notLateRule = Heimdall.members().that().areNotLate().should().notBeLate();
    for (final entry in [(lateRule, lateNames), (notLateRule, nonLateNames)]) {
      final rule = entry.$1;
      final selected = rule.selector(project).where((member) => rule.predicate.test(member, project));
      expect(selected.map((member) => member.name), unorderedEquals(entry.$2));
      final report = rule.check(project)..assertNoFindings();
      expect(report.checkedCount, entry.$2.length);
    }
  });

  test('late final is composed from its two written modifiers', () {
    final rule = Heimdall.fields().that().areLate().and().areFinal().should().beLate().and().beFinal();
    final selected = rule.selector(project).where((member) => rule.predicate.test(member, project));
    expect(selected.map((member) => member.name), unorderedEquals(lateFinalNames));
    final combined = rule.check(project)..assertNoFindings();
    expect(combined.checkedCount, lateFinalNames.length);

    final report = Heimdall.fields().that().areLate().should().beLate().and().beFinal().check(project);
    expect(report.findings, hasLength(3));
    expect(report.findings.every((finding) => finding.message.endsWith('should be final')), isTrue);
  });

  test('late conditions report individual field locations', () {
    final report = Heimdall.fields().that().areLate().should().notBeLate().check(project);
    expect(report.checkedCount, lateNames.length);
    expect(
      report.findings.map((finding) => finding.message),
      unorderedEquals([
        for (final name in lateNames) 'FieldModifiers.$name should be not late',
      ]),
    );
    for (final name in ['first', 'second']) {
      final member = owner.members.singleWhere((member) => member.name == name);
      final finding = report.findings.singleWhere((finding) => finding.message.startsWith('FieldModifiers.$name '));
      expect(finding.filePath, member.sourcePath);
      expect(finding.line, member.line);
      expect(finding.column, member.location.columnNumber);
    }
  });

  test('neither late condition treats methods or constructors as fields', () {
    expect(Heimdall.methods().should().beLate().check(project).findings, hasLength(2));
    expect(Heimdall.methods().should().notBeLate().check(project).findings, hasLength(2));
    expect(Heimdall.constructors().should().beLate().check(project).findings, hasLength(1));
    expect(Heimdall.constructors().should().notBeLate().check(project).findings, hasLength(1));
  });

  test('late conditions participate in rule inversion', () {
    final report = Heimdall.noMembers().that().areLate().should().beLate().check(project);
    expect(report.checkedCount, lateNames.length);
    expect(report.findings, hasLength(lateNames.length));
    Heimdall.noMembers().that().areLate().should().notBeLate().check(project).assertNoFindings();
  });
}
