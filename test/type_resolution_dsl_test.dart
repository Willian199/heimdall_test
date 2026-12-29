import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/type_resolution/local');
  HeimdallDeclaration declaration(String name) => project.typeDeclarations.singleWhere((item) => item.name == name);
  HeimdallMember marker(String owner) => declaration(owner).members.singleWhere((item) => item.name == 'marker');

  ClassPredicateBuilder type(String name) => Heimdall.classes().that().haveTypeName(name);
  MemberPredicateBuilder member(String owner) =>
      Heimdall.methods().that().haveName('marker').and().areDeclaredInClassesThat(HeimdallPredicate('owner $owner', (item, _) => item.name == owner));
  for (final resolution in TypeResolution.values) {
    final hierarchy = resolution == TypeResolution.hierarchy;
    test('extend lists and member owners forward $resolution', () {
      const subject = 'ViaSuperclass';
      final any = type(subject).should().extendAnyOf(['Missing', 'B'], resolution: resolution).check(project);
      final all = type(subject).should().extendAllOf(['B', 'B'], resolution: resolution).check(project);
      final none = type(subject).should().extendNoneOf(['Missing', 'B'], resolution: resolution).check(project);
      expect(any.findings.isEmpty, hierarchy);
      expect(all.findings.isEmpty, hierarchy);
      expect(none.findings.isEmpty, !hierarchy);
      expect(
        type(subject).and().extendAnyOf(['Missing', 'B'], resolution: resolution).should().predicate.test(declaration(subject), project),
        hierarchy,
      );
      expect(type(subject).and().extendAllOf(['B', 'B'], resolution: resolution).should().predicate.test(declaration(subject), project), hierarchy);
      expect(
        type(subject).and().extendNoneOf(['Missing', 'B'], resolution: resolution).should().predicate.test(declaration(subject), project),
        !hierarchy,
      );
      expect(member(subject).should().beDeclaredInClassesThatExtend('B', resolution: resolution).check(project).findings.isEmpty, hierarchy);
      expect(member(subject).should().notBeDeclaredInClassesThatExtend('B', resolution: resolution).check(project).findings.isEmpty, !hierarchy);
      expect(
        member(subject).and().areDeclaredInClassesThatExtend('B', resolution: resolution).should().predicate.test(marker(subject), project),
        hierarchy,
      );
      expect(
        member(subject).and().areNotDeclaredInClassesThatExtend('B', resolution: resolution).should().predicate.test(marker(subject), project),
        !hierarchy,
      );
      expect(
        member(subject).should().beDeclaredInClassesThatExtendAnyOf(['Missing', 'B'], resolution: resolution).check(project).findings.isEmpty,
        hierarchy,
      );
      expect(
        member(subject).should().beDeclaredInClassesThatExtendAllOf(['B', 'B'], resolution: resolution).check(project).findings.isEmpty,
        hierarchy,
      );
      expect(
        member(subject).should().beDeclaredInClassesThatExtendNoneOf(['Missing', 'B'], resolution: resolution).check(project).findings.isEmpty,
        !hierarchy,
      );
      expect(
        member(
          subject,
        ).and().areDeclaredInClassesThatExtendAnyOf(['Missing', 'B'], resolution: resolution).should().predicate.test(marker(subject), project),
        hierarchy,
      );
      expect(
        member(
          subject,
        ).and().areDeclaredInClassesThatExtendAllOf(['B', 'B'], resolution: resolution).should().predicate.test(marker(subject), project),
        hierarchy,
      );
      expect(
        member(
          subject,
        ).and().areDeclaredInClassesThatExtendNoneOf(['Missing', 'B'], resolution: resolution).should().predicate.test(marker(subject), project),
        !hierarchy,
      );
      expect(() => type(subject).should().extendAnyOf([], resolution: resolution), throwsArgumentError);
      expect(() => type(subject).and().extendAllOf([], resolution: resolution), throwsArgumentError);
      expect(() => member(subject).should().beDeclaredInClassesThatExtendNoneOf([], resolution: resolution), throwsArgumentError);
    });

    test('extend generic list variants compare every supplied argument with $resolution', () {
      const subject = 'IntExtends';
      for (final query in ['ValueContract', 'ValueContract<int>', 'ValueContract<num>', 'ValueContract<String>', 'ValueContract<dynamic>']) {
        final matches = hierarchy && (query == 'ValueContract' || query == 'ValueContract<int>');
        expect(type(subject).should().extendAnyOf(['Missing', query], resolution: resolution).check(project).findings.isEmpty, matches);
        expect(type(subject).should().extendAllOf([query, query], resolution: resolution).check(project).findings.isEmpty, matches);
        expect(type(subject).should().extendNoneOf(['Missing', query], resolution: resolution).check(project).findings.isEmpty, !matches);
        expect(
          member(subject).should().beDeclaredInClassesThatExtendAnyOf(['Missing', query], resolution: resolution).check(project).findings.isEmpty,
          matches,
        );
        expect(
          member(subject).and().areDeclaredInClassesThatExtend(query, resolution: resolution).should().predicate.test(marker(subject), project),
          matches,
        );
      }
    });

    test('extend generic lists reject a mismatch in either argument with $resolution', () {
      const matching = 'Pair<B, C>';
      for (final mismatching in ['Pair<C, C>', 'Pair<B, B>', 'Pair<B>', 'Pair<B, C, B>']) {
        for (final queries in [
          [matching, mismatching],
          [mismatching, matching],
        ]) {
          type('PairExtends').should().extendAnyOf(queries, resolution: resolution).check(project).assertNoFindings();
          expect(type('PairExtends').should().extendAllOf(queries, resolution: resolution).check(project).findings, isNotEmpty);
          expect(type('PairExtends').should().extendNoneOf(queries, resolution: resolution).check(project).findings, isNotEmpty);
          expect(
            member(
              'PairExtends',
            ).and().areDeclaredInClassesThatExtendAllOf(queries, resolution: resolution).should().predicate.test(marker('PairExtends'), project),
            false,
          );
        }
      }
    });

    test('implement lists and member owners forward $resolution', () {
      const subject = 'ViaInterface';
      final any = type(subject).should().implementAnyOf(['Missing', 'B'], resolution: resolution).check(project);
      final all = type(subject).should().implementAllOf(['B', 'B'], resolution: resolution).check(project);
      final none = type(subject).should().implementNoneOf(['Missing', 'B'], resolution: resolution).check(project);
      expect(any.findings.isEmpty, hierarchy);
      expect(all.findings.isEmpty, hierarchy);
      expect(none.findings.isEmpty, !hierarchy);
      expect(
        type(subject).and().implementAnyOf(['Missing', 'B'], resolution: resolution).should().predicate.test(declaration(subject), project),
        hierarchy,
      );
      expect(
        type(subject).and().implementAllOf(['B', 'B'], resolution: resolution).should().predicate.test(declaration(subject), project),
        hierarchy,
      );
      expect(
        type(subject).and().implementNoneOf(['Missing', 'B'], resolution: resolution).should().predicate.test(declaration(subject), project),
        !hierarchy,
      );
      expect(member(subject).should().beDeclaredInClassesThatImplement('B', resolution: resolution).check(project).findings.isEmpty, hierarchy);
      expect(member(subject).should().notBeDeclaredInClassesThatImplement('B', resolution: resolution).check(project).findings.isEmpty, !hierarchy);
      expect(
        member(subject).and().areDeclaredInClassesThatImplement('B', resolution: resolution).should().predicate.test(marker(subject), project),
        hierarchy,
      );
      expect(
        member(subject).and().areNotDeclaredInClassesThatImplement('B', resolution: resolution).should().predicate.test(marker(subject), project),
        !hierarchy,
      );
      expect(
        member(subject).should().beDeclaredInClassesThatImplementAnyOf(['Missing', 'B'], resolution: resolution).check(project).findings.isEmpty,
        hierarchy,
      );
      expect(
        member(subject).should().beDeclaredInClassesThatImplementAllOf(['B', 'B'], resolution: resolution).check(project).findings.isEmpty,
        hierarchy,
      );
      expect(
        member(subject).should().beDeclaredInClassesThatImplementNoneOf(['Missing', 'B'], resolution: resolution).check(project).findings.isEmpty,
        !hierarchy,
      );
      expect(
        member(
          subject,
        ).and().areDeclaredInClassesThatImplementAnyOf(['Missing', 'B'], resolution: resolution).should().predicate.test(marker(subject), project),
        hierarchy,
      );
      expect(
        member(
          subject,
        ).and().areDeclaredInClassesThatImplementAllOf(['B', 'B'], resolution: resolution).should().predicate.test(marker(subject), project),
        hierarchy,
      );
      expect(
        member(
          subject,
        ).and().areDeclaredInClassesThatImplementNoneOf(['Missing', 'B'], resolution: resolution).should().predicate.test(marker(subject), project),
        !hierarchy,
      );
      expect(() => type(subject).should().implementAnyOf([], resolution: resolution), throwsArgumentError);
      expect(() => type(subject).and().implementAllOf([], resolution: resolution), throwsArgumentError);
      expect(() => member(subject).should().beDeclaredInClassesThatImplementNoneOf([], resolution: resolution), throwsArgumentError);
    });

    test('implement generic list variants compare every supplied argument with $resolution', () {
      const subject = 'IntImplements';
      for (final query in ['ValueContract', 'ValueContract<int>', 'ValueContract<num>', 'ValueContract<String>', 'ValueContract<dynamic>']) {
        final matches = hierarchy && (query == 'ValueContract' || query == 'ValueContract<int>');
        expect(type(subject).should().implementAnyOf(['Missing', query], resolution: resolution).check(project).findings.isEmpty, matches);
        expect(type(subject).should().implementAllOf([query, query], resolution: resolution).check(project).findings.isEmpty, matches);
        expect(type(subject).should().implementNoneOf(['Missing', query], resolution: resolution).check(project).findings.isEmpty, !matches);
        expect(
          member(subject).should().beDeclaredInClassesThatImplementAnyOf(['Missing', query], resolution: resolution).check(project).findings.isEmpty,
          matches,
        );
        expect(
          member(subject).and().areDeclaredInClassesThatImplement(query, resolution: resolution).should().predicate.test(marker(subject), project),
          matches,
        );
      }
    });
    test('applyMixin lists and member owners forward $resolution', () {
      const subject = 'ViaMixin';
      final any = type(subject).should().applyMixinAnyOf(['Missing', 'B'], resolution: resolution).check(project);
      final all = type(subject).should().applyMixinAllOf(['B', 'B'], resolution: resolution).check(project);
      final none = type(subject).should().applyMixinNoneOf(['Missing', 'B'], resolution: resolution).check(project);
      expect(any.findings.isEmpty, hierarchy);
      expect(all.findings.isEmpty, hierarchy);
      expect(none.findings.isEmpty, !hierarchy);
      expect(
        type(subject).and().applyMixinAnyOf(['Missing', 'B'], resolution: resolution).should().predicate.test(declaration(subject), project),
        hierarchy,
      );
      expect(
        type(subject).and().applyMixinAllOf(['B', 'B'], resolution: resolution).should().predicate.test(declaration(subject), project),
        hierarchy,
      );
      expect(
        type(subject).and().applyMixinNoneOf(['Missing', 'B'], resolution: resolution).should().predicate.test(declaration(subject), project),
        !hierarchy,
      );
      expect(member(subject).should().beDeclaredInClassesThatApplyMixin('B', resolution: resolution).check(project).findings.isEmpty, hierarchy);
      expect(member(subject).should().notBeDeclaredInClassesThatApplyMixin('B', resolution: resolution).check(project).findings.isEmpty, !hierarchy);
      expect(
        member(subject).and().areDeclaredInClassesThatApplyMixin('B', resolution: resolution).should().predicate.test(marker(subject), project),
        hierarchy,
      );
      expect(
        member(subject).and().areNotDeclaredInClassesThatApplyMixin('B', resolution: resolution).should().predicate.test(marker(subject), project),
        !hierarchy,
      );
      expect(
        member(subject).should().beDeclaredInClassesThatApplyMixinAnyOf(['Missing', 'B'], resolution: resolution).check(project).findings.isEmpty,
        hierarchy,
      );
      expect(
        member(subject).should().beDeclaredInClassesThatApplyMixinAllOf(['B', 'B'], resolution: resolution).check(project).findings.isEmpty,
        hierarchy,
      );
      expect(
        member(subject).should().beDeclaredInClassesThatApplyMixinNoneOf(['Missing', 'B'], resolution: resolution).check(project).findings.isEmpty,
        !hierarchy,
      );
      expect(
        member(
          subject,
        ).and().areDeclaredInClassesThatApplyMixinAnyOf(['Missing', 'B'], resolution: resolution).should().predicate.test(marker(subject), project),
        hierarchy,
      );
      expect(
        member(
          subject,
        ).and().areDeclaredInClassesThatApplyMixinAllOf(['B', 'B'], resolution: resolution).should().predicate.test(marker(subject), project),
        hierarchy,
      );
      expect(
        member(
          subject,
        ).and().areDeclaredInClassesThatApplyMixinNoneOf(['Missing', 'B'], resolution: resolution).should().predicate.test(marker(subject), project),
        !hierarchy,
      );
      expect(() => type(subject).should().applyMixinAnyOf([], resolution: resolution), throwsArgumentError);
      expect(() => type(subject).and().applyMixinAllOf([], resolution: resolution), throwsArgumentError);
      expect(() => member(subject).should().beDeclaredInClassesThatApplyMixinNoneOf([], resolution: resolution), throwsArgumentError);
    });

    test('applyMixin generic list variants compare every supplied argument with $resolution', () {
      const subject = 'IntValue';
      for (final query in ['ValueContract', 'ValueContract<int>', 'ValueContract<num>', 'ValueContract<String>', 'ValueContract<dynamic>']) {
        final matches = hierarchy && (query == 'ValueContract' || query == 'ValueContract<int>');
        expect(type(subject).should().applyMixinAnyOf(['Missing', query], resolution: resolution).check(project).findings.isEmpty, matches);
        expect(type(subject).should().applyMixinAllOf([query, query], resolution: resolution).check(project).findings.isEmpty, matches);
        expect(type(subject).should().applyMixinNoneOf(['Missing', query], resolution: resolution).check(project).findings.isEmpty, !matches);
        expect(
          member(subject).should().beDeclaredInClassesThatApplyMixinAnyOf(['Missing', query], resolution: resolution).check(project).findings.isEmpty,
          matches,
        );
        expect(
          member(subject).and().areDeclaredInClassesThatApplyMixin(query, resolution: resolution).should().predicate.test(marker(subject), project),
          matches,
        );
      }
    });
  }

  test('assignability lists and member adapters retain unrestricted initial edges', () {
    for (final subject in ['ViaSuperclass', 'ViaInterface', 'ViaMixin', 'InheritedMixin']) {
      type(subject).should().beAssignableToAnyOf(['Missing', 'B']).check(project).assertNoFindings();
      type(subject).should().beAssignableToAllOf(['B', 'Object']).check(project).assertNoFindings();
      type(subject).should().beAssignableToNoneOf(['Missing', 'Unrelated']).check(project).assertNoFindings();
      expect(type(subject).and().areAssignableToAnyOf(['Missing', 'B']).should().bePublic().check(project).checkedCount, 1);
      expect(type(subject).and().areAssignableToAllOf(['B', 'Object']).should().bePublic().check(project).checkedCount, 1);
      expect(type(subject).and().areAssignableToNoneOf(['Missing', 'Unrelated']).should().bePublic().check(project).checkedCount, 1);
      member(subject).should().beDeclaredInClassesAssignableTo('B').check(project).assertNoFindings();
      expect(member(subject).and().areDeclaredInClassesAssignableTo('B').should().bePublic().check(project).checkedCount, 1);
    }
  });
}
