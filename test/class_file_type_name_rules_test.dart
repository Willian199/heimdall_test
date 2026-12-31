import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/class_file_type_names');
  test('class and file type-name fixtures parse', () {
    Heimdall.code().shouldParse().check(project).assertNoFindings();
  });
  group('class reference', () {
    final cases =
        <
          ({
            String name,
            bool negative,
            ClassPredicateBuilder Function(ClassPredicateBuilder, String) select,
            HeimdallRule<HeimdallDeclaration> Function(ClassShouldBuilder, String) require,
          })
        >[
          (
            name: 'referenceType / referenceType',
            negative: false,
            select: (b, marker) => b.referenceType('State<List<model.Tipo$marker>>'),
            require: (b, marker) => b.referenceType('State<List<model.Tipo$marker>>'),
          ),
          (
            name: 'notReferenceType / notReferenceType',
            negative: true,
            select: (b, marker) => b.notReferenceType('State<List<model.Tipo$marker>>'),
            require: (b, marker) => b.notReferenceType('State<List<model.Tipo$marker>>'),
          ),
        ];
    for (final rule in cases) {
      for (final marker in ['', '?', '!']) {
        test('${rule.name}, marker "$marker"', () {
          final matches = rule.negative == (marker == '!');
          final selected = rule
              .select(Heimdall.classes().that().haveTypeName('ReferenceSubject').and(), marker)
              .should()
              .haveTypeName('ReferenceSubject')
              .allowEmpty()
              .check(project);
          final checked = rule.require(Heimdall.classes().that().haveTypeName('ReferenceSubject').should(), marker).check(project);
          expect(selected.checkedCount, matches ? 1 : 0);
          selected.assertNoFindings();
          expect(checked.checkedCount, 1);
          expect(checked.hasFindings, !matches);
        });
      }
    }
  });
  group('class annotation', () {
    final cases =
        <
          ({
            String name,
            bool negative,
            ClassPredicateBuilder Function(ClassPredicateBuilder, String) select,
            HeimdallRule<HeimdallDeclaration> Function(ClassShouldBuilder, String) require,
          })
        >[
          (
            name: 'areAnnotatedWith / beAnnotatedWith',
            negative: false,
            select: (b, marker) => b.areAnnotatedWith('Mark<List<Tipo$marker>>'),
            require: (b, marker) => b.beAnnotatedWith('Mark<List<Tipo$marker>>'),
          ),
          (
            name: 'areNotAnnotatedWith / notBeAnnotatedWith',
            negative: true,
            select: (b, marker) => b.areNotAnnotatedWith('Mark<List<Tipo$marker>>'),
            require: (b, marker) => b.notBeAnnotatedWith('Mark<List<Tipo$marker>>'),
          ),
          (
            name: 'areAnnotatedWithAnyOf / beAnnotatedWithAnyOf',
            negative: false,
            select: (b, marker) => b.areAnnotatedWithAnyOf(['Missing', 'Mark<List<Tipo$marker>>']),
            require: (b, marker) => b.beAnnotatedWithAnyOf(['Missing', 'Mark<List<Tipo$marker>>']),
          ),
          (
            name: 'areAnnotatedWithAllOf / beAnnotatedWithAllOf',
            negative: false,
            select: (b, marker) => b.areAnnotatedWithAllOf(['Mark', 'Mark<List<Tipo$marker>>']),
            require: (b, marker) => b.beAnnotatedWithAllOf(['Mark', 'Mark<List<Tipo$marker>>']),
          ),
          (
            name: 'areAnnotatedWithNoneOf / beAnnotatedWithNoneOf',
            negative: true,
            select: (b, marker) => b.areAnnotatedWithNoneOf(['Missing', 'Mark<List<Tipo$marker>>']),
            require: (b, marker) => b.beAnnotatedWithNoneOf(['Missing', 'Mark<List<Tipo$marker>>']),
          ),
        ];
    for (final rule in cases) {
      for (final marker in ['', '?', '!']) {
        test('${rule.name}, marker "$marker"', () {
          final matches = rule.negative == (marker == '!');
          final selected = rule
              .select(Heimdall.classes().that().haveTypeName('AnnotatedSubject').and(), marker)
              .should()
              .haveTypeName('AnnotatedSubject')
              .allowEmpty()
              .check(project);
          final checked = rule.require(Heimdall.classes().that().haveTypeName('AnnotatedSubject').should(), marker).check(project);
          expect(selected.checkedCount, matches ? 1 : 0);
          selected.assertNoFindings();
          expect(checked.checkedCount, 1);
          expect(checked.hasFindings, !matches);
        });
      }
    }
  });
  group('member annotation', () {
    final cases =
        <
          ({
            String name,
            bool negative,
            MemberPredicateBuilder Function(MemberPredicateBuilder, String) select,
            HeimdallRule<HeimdallMember> Function(MemberShouldBuilder, String) require,
          })
        >[
          (
            name: 'areAnnotatedWith / beAnnotatedWith',
            negative: false,
            select: (b, marker) => b.areAnnotatedWith('Mark<List<Tipo$marker>>'),
            require: (b, marker) => b.beAnnotatedWith('Mark<List<Tipo$marker>>'),
          ),
          (
            name: 'areNotAnnotatedWith / notBeAnnotatedWith',
            negative: true,
            select: (b, marker) => b.areNotAnnotatedWith('Mark<List<Tipo$marker>>'),
            require: (b, marker) => b.notBeAnnotatedWith('Mark<List<Tipo$marker>>'),
          ),
          (
            name: 'areAnnotatedWithAnyOf / beAnnotatedWithAnyOf',
            negative: false,
            select: (b, marker) => b.areAnnotatedWithAnyOf(['Missing', 'Mark<List<Tipo$marker>>']),
            require: (b, marker) => b.beAnnotatedWithAnyOf(['Missing', 'Mark<List<Tipo$marker>>']),
          ),
          (
            name: 'areAnnotatedWithAllOf / beAnnotatedWithAllOf',
            negative: false,
            select: (b, marker) => b.areAnnotatedWithAllOf(['Mark', 'Mark<List<Tipo$marker>>']),
            require: (b, marker) => b.beAnnotatedWithAllOf(['Mark', 'Mark<List<Tipo$marker>>']),
          ),
          (
            name: 'areAnnotatedWithNoneOf / beAnnotatedWithNoneOf',
            negative: true,
            select: (b, marker) => b.areAnnotatedWithNoneOf(['Missing', 'Mark<List<Tipo$marker>>']),
            require: (b, marker) => b.beAnnotatedWithNoneOf(['Missing', 'Mark<List<Tipo$marker>>']),
          ),
        ];
    for (final rule in cases) {
      for (final marker in ['', '?', '!']) {
        test('${rule.name}, marker "$marker"', () {
          final matches = rule.negative == (marker == '!');
          final selected = rule
              .select(Heimdall.methods().that().haveName('tagged').and(), marker)
              .should()
              .haveName('tagged')
              .allowEmpty()
              .check(project);
          final checked = rule.require(Heimdall.methods().that().haveName('tagged').should(), marker).check(project);
          expect(selected.checkedCount, matches ? 1 : 0);
          selected.assertNoFindings();
          expect(checked.checkedCount, 1);
          expect(checked.hasFindings, !matches);
        });
      }
    }
  });
  group('file extension', () {
    final cases =
        <
          ({
            String name,
            bool negative,
            FilePredicateBuilder Function(FilePredicateBuilder, String) select,
            HeimdallRule<HeimdallSourceFile> Function(FileShouldBuilder, String) require,
          })
        >[
          (
            name: 'declareExtensionOn / declareExtensionOn',
            negative: false,
            select: (b, marker) => b.declareExtensionOn('State<List<Tipo$marker>>'),
            require: (b, marker) => b.declareExtensionOn('State<List<Tipo$marker>>'),
          ),
          (
            name: 'notDeclareExtensionOn / notDeclareExtensionOn',
            negative: true,
            select: (b, marker) => b.notDeclareExtensionOn('State<List<Tipo$marker>>'),
            require: (b, marker) => b.notDeclareExtensionOn('State<List<Tipo$marker>>'),
          ),
          (
            name: 'declareAnyExtensionOn / declareAnyExtensionOn',
            negative: false,
            select: (b, marker) => b.declareAnyExtensionOn(['Missing', 'State<List<Tipo$marker>>']),
            require: (b, marker) => b.declareAnyExtensionOn(['Missing', 'State<List<Tipo$marker>>']),
          ),
          (
            name: 'declareAllExtensionsOn / declareAllExtensionsOn',
            negative: false,
            select: (b, marker) => b.declareAllExtensionsOn(['State', 'State<List<Tipo$marker>>']),
            require: (b, marker) => b.declareAllExtensionsOn(['State', 'State<List<Tipo$marker>>']),
          ),
          (
            name: 'declareNoExtensionsOn / declareNoExtensionsOn',
            negative: true,
            select: (b, marker) => b.declareNoExtensionsOn(['Missing', 'State<List<Tipo$marker>>']),
            require: (b, marker) => b.declareNoExtensionsOn(['Missing', 'State<List<Tipo$marker>>']),
          ),
        ];
    for (final rule in cases) {
      for (final marker in ['', '?', '!']) {
        test('${rule.name}, marker "$marker"', () {
          final matches = rule.negative == (marker == '!');
          final selected = rule
              .select(Heimdall.files().that().haveName('extensions.dart').and(), marker)
              .should()
              .haveName('extensions.dart')
              .allowEmpty()
              .check(project);
          final checked = rule.require(Heimdall.files().that().haveName('extensions.dart').should(), marker).check(project);
          expect(selected.checkedCount, matches ? 1 : 0);
          selected.assertNoFindings();
          expect(checked.checkedCount, 1);
          expect(checked.hasFindings, !matches);
        });
      }
    }
  });
  group('file constructor', () {
    final cases =
        <
          ({
            String name,
            bool negative,
            FilePredicateBuilder Function(FilePredicateBuilder, String) select,
            HeimdallRule<HeimdallSourceFile> Function(FileShouldBuilder, String) require,
          })
        >[
          (
            name: 'callConstructorWithArguments / callConstructorWithArguments',
            negative: false,
            select: (b, marker) => b.callConstructorWithArguments('State<List<model.Tipo$marker>>'),
            require: (b, marker) => b.callConstructorWithArguments('State<List<model.Tipo$marker>>'),
          ),
          (
            name: 'notCallConstructorWithArguments / notCallConstructorWithArguments',
            negative: true,
            select: (b, marker) => b.notCallConstructorWithArguments('State<List<model.Tipo$marker>>'),
            require: (b, marker) => b.notCallConstructorWithArguments('State<List<model.Tipo$marker>>'),
          ),
          (
            name: 'callAnyConstructorWithArguments / callAnyConstructorWithArguments',
            negative: false,
            select: (b, marker) => b.callAnyConstructorWithArguments(['Missing', 'State<List<model.Tipo$marker>>']),
            require: (b, marker) => b.callAnyConstructorWithArguments(['Missing', 'State<List<model.Tipo$marker>>']),
          ),
          (
            name: 'callAllConstructorsWithArguments / callAllConstructorsWithArguments',
            negative: false,
            select: (b, marker) => b.callAllConstructorsWithArguments(['State', 'State<List<model.Tipo$marker>>']),
            require: (b, marker) => b.callAllConstructorsWithArguments(['State', 'State<List<model.Tipo$marker>>']),
          ),
          (
            name: 'callNoConstructorsWithArguments / callNoConstructorsWithArguments',
            negative: true,
            select: (b, marker) => b.callNoConstructorsWithArguments(['Missing', 'State<List<model.Tipo$marker>>']),
            require: (b, marker) => b.callNoConstructorsWithArguments(['Missing', 'State<List<model.Tipo$marker>>']),
          ),
        ];
    for (final rule in cases) {
      for (final marker in ['', '?', '!']) {
        test('${rule.name}, marker "$marker"', () {
          final matches = rule.negative == (marker == '!');
          final selected = rule
              .select(Heimdall.files().that().haveName('calls.dart').and(), marker)
              .should()
              .haveName('calls.dart')
              .allowEmpty()
              .check(project);
          final checked = rule.require(Heimdall.files().that().haveName('calls.dart').should(), marker).check(project);
          expect(selected.checkedCount, matches ? 1 : 0);
          selected.assertNoFindings();
          expect(checked.checkedCount, 1);
          expect(checked.hasFindings, !matches);
        });
      }
    }
  });
  group('member constructor', () {
    final cases =
        <
          ({
            String name,
            bool negative,
            MemberPredicateBuilder Function(MemberPredicateBuilder, String) select,
            HeimdallRule<HeimdallMember> Function(MemberShouldBuilder, String) require,
          })
        >[
          (
            name: 'callConstructorWithArguments / callConstructorWithArguments',
            negative: false,
            select: (b, marker) => b.callConstructorWithArguments('State<List<model.Tipo$marker>>'),
            require: (b, marker) => b.callConstructorWithArguments('State<List<model.Tipo$marker>>'),
          ),
          (
            name: 'notCallConstructorWithArguments / notCallConstructorWithArguments',
            negative: true,
            select: (b, marker) => b.notCallConstructorWithArguments('State<List<model.Tipo$marker>>'),
            require: (b, marker) => b.notCallConstructorWithArguments('State<List<model.Tipo$marker>>'),
          ),
          (
            name: 'callAnyConstructorWithArguments / callAnyConstructorWithArguments',
            negative: false,
            select: (b, marker) => b.callAnyConstructorWithArguments(['Missing', 'State<List<model.Tipo$marker>>']),
            require: (b, marker) => b.callAnyConstructorWithArguments(['Missing', 'State<List<model.Tipo$marker>>']),
          ),
          (
            name: 'callAllConstructorsWithArguments / callAllConstructorsWithArguments',
            negative: false,
            select: (b, marker) => b.callAllConstructorsWithArguments(['State', 'State<List<model.Tipo$marker>>']),
            require: (b, marker) => b.callAllConstructorsWithArguments(['State', 'State<List<model.Tipo$marker>>']),
          ),
          (
            name: 'callNoConstructorsWithArguments / callNoConstructorsWithArguments',
            negative: true,
            select: (b, marker) => b.callNoConstructorsWithArguments(['Missing', 'State<List<model.Tipo$marker>>']),
            require: (b, marker) => b.callNoConstructorsWithArguments(['Missing', 'State<List<model.Tipo$marker>>']),
          ),
        ];
    for (final rule in cases) {
      for (final marker in ['', '?', '!']) {
        test('${rule.name}, marker "$marker"', () {
          final matches = rule.negative == (marker == '!');
          final selected = rule
              .select(Heimdall.methods().that().haveName('make').and(), marker)
              .should()
              .haveName('make')
              .allowEmpty()
              .check(project);
          final checked = rule.require(Heimdall.methods().that().haveName('make').should(), marker).check(project);
          expect(selected.checkedCount, matches ? 1 : 0);
          selected.assertNoFindings();
          expect(checked.checkedCount, 1);
          expect(checked.hasFindings, !matches);
        });
      }
    }
  });
}
