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
            ClassPredicateBuilder Function(ClassPredicateBuilder, bool?) select,
            HeimdallRule<HeimdallDeclaration> Function(ClassShouldBuilder, bool?) require,
          })
        >[
          (
            name: 'referenceType / referenceType',
            negative: false,
            select: (b, strict) =>
                strict == null ? b.referenceType('State<List<model.Tipo>>') : b.referenceType('State<List<model.Tipo>>', strictNullability: strict),
            require: (b, strict) =>
                strict == null ? b.referenceType('State<List<model.Tipo>>') : b.referenceType('State<List<model.Tipo>>', strictNullability: strict),
          ),
          (
            name: 'notReferenceType / notReferenceType',
            negative: true,
            select: (b, strict) => strict == null
                ? b.notReferenceType('State<List<model.Tipo>>')
                : b.notReferenceType('State<List<model.Tipo>>', strictNullability: strict),
            require: (b, strict) => strict == null
                ? b.notReferenceType('State<List<model.Tipo>>')
                : b.notReferenceType('State<List<model.Tipo>>', strictNullability: strict),
          ),
        ];
    for (final rule in cases) {
      for (final strict in <bool?>[null, true, false]) {
        test('${rule.name}, strictNullability=$strict', () {
          final matches = rule.negative ? strict == true : strict != true;
          final selected = rule
              .select(Heimdall.classes().that().haveTypeName('ReferenceSubject').and(), strict)
              .should()
              .haveTypeName('ReferenceSubject')
              .allowEmpty()
              .check(project);
          final checked = rule.require(Heimdall.classes().that().haveTypeName('ReferenceSubject').should(), strict).check(project);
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
            ClassPredicateBuilder Function(ClassPredicateBuilder, bool?) select,
            HeimdallRule<HeimdallDeclaration> Function(ClassShouldBuilder, bool?) require,
          })
        >[
          (
            name: 'areAnnotatedWith / beAnnotatedWith',
            negative: false,
            select: (b, strict) =>
                strict == null ? b.areAnnotatedWith('Mark<List<Tipo>>') : b.areAnnotatedWith('Mark<List<Tipo>>', strictNullability: strict),
            require: (b, strict) =>
                strict == null ? b.beAnnotatedWith('Mark<List<Tipo>>') : b.beAnnotatedWith('Mark<List<Tipo>>', strictNullability: strict),
          ),
          (
            name: 'areNotAnnotatedWith / notBeAnnotatedWith',
            negative: true,
            select: (b, strict) =>
                strict == null ? b.areNotAnnotatedWith('Mark<List<Tipo>>') : b.areNotAnnotatedWith('Mark<List<Tipo>>', strictNullability: strict),
            require: (b, strict) =>
                strict == null ? b.notBeAnnotatedWith('Mark<List<Tipo>>') : b.notBeAnnotatedWith('Mark<List<Tipo>>', strictNullability: strict),
          ),
          (
            name: 'areAnnotatedWithAnyOf / beAnnotatedWithAnyOf',
            negative: false,
            select: (b, strict) => strict == null
                ? b.areAnnotatedWithAnyOf(['Missing', 'Mark<List<Tipo>>'])
                : b.areAnnotatedWithAnyOf(['Missing', 'Mark<List<Tipo>>'], strictNullability: strict),
            require: (b, strict) => strict == null
                ? b.beAnnotatedWithAnyOf(['Missing', 'Mark<List<Tipo>>'])
                : b.beAnnotatedWithAnyOf(['Missing', 'Mark<List<Tipo>>'], strictNullability: strict),
          ),
          (
            name: 'areAnnotatedWithAllOf / beAnnotatedWithAllOf',
            negative: false,
            select: (b, strict) => strict == null
                ? b.areAnnotatedWithAllOf(['Mark', 'Mark<List<Tipo>>'])
                : b.areAnnotatedWithAllOf(['Mark', 'Mark<List<Tipo>>'], strictNullability: strict),
            require: (b, strict) => strict == null
                ? b.beAnnotatedWithAllOf(['Mark', 'Mark<List<Tipo>>'])
                : b.beAnnotatedWithAllOf(['Mark', 'Mark<List<Tipo>>'], strictNullability: strict),
          ),
          (
            name: 'areAnnotatedWithNoneOf / beAnnotatedWithNoneOf',
            negative: true,
            select: (b, strict) => strict == null
                ? b.areAnnotatedWithNoneOf(['Missing', 'Mark<List<Tipo>>'])
                : b.areAnnotatedWithNoneOf(['Missing', 'Mark<List<Tipo>>'], strictNullability: strict),
            require: (b, strict) => strict == null
                ? b.beAnnotatedWithNoneOf(['Missing', 'Mark<List<Tipo>>'])
                : b.beAnnotatedWithNoneOf(['Missing', 'Mark<List<Tipo>>'], strictNullability: strict),
          ),
        ];
    for (final rule in cases) {
      for (final strict in <bool?>[null, true, false]) {
        test('${rule.name}, strictNullability=$strict', () {
          final matches = rule.negative ? strict == true : strict != true;
          final selected = rule
              .select(Heimdall.classes().that().haveTypeName('AnnotatedSubject').and(), strict)
              .should()
              .haveTypeName('AnnotatedSubject')
              .allowEmpty()
              .check(project);
          final checked = rule.require(Heimdall.classes().that().haveTypeName('AnnotatedSubject').should(), strict).check(project);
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
            MemberPredicateBuilder Function(MemberPredicateBuilder, bool?) select,
            HeimdallRule<HeimdallMember> Function(MemberShouldBuilder, bool?) require,
          })
        >[
          (
            name: 'areAnnotatedWith / beAnnotatedWith',
            negative: false,
            select: (b, strict) =>
                strict == null ? b.areAnnotatedWith('Mark<List<Tipo>>') : b.areAnnotatedWith('Mark<List<Tipo>>', strictNullability: strict),
            require: (b, strict) =>
                strict == null ? b.beAnnotatedWith('Mark<List<Tipo>>') : b.beAnnotatedWith('Mark<List<Tipo>>', strictNullability: strict),
          ),
          (
            name: 'areNotAnnotatedWith / notBeAnnotatedWith',
            negative: true,
            select: (b, strict) =>
                strict == null ? b.areNotAnnotatedWith('Mark<List<Tipo>>') : b.areNotAnnotatedWith('Mark<List<Tipo>>', strictNullability: strict),
            require: (b, strict) =>
                strict == null ? b.notBeAnnotatedWith('Mark<List<Tipo>>') : b.notBeAnnotatedWith('Mark<List<Tipo>>', strictNullability: strict),
          ),
          (
            name: 'areAnnotatedWithAnyOf / beAnnotatedWithAnyOf',
            negative: false,
            select: (b, strict) => strict == null
                ? b.areAnnotatedWithAnyOf(['Missing', 'Mark<List<Tipo>>'])
                : b.areAnnotatedWithAnyOf(['Missing', 'Mark<List<Tipo>>'], strictNullability: strict),
            require: (b, strict) => strict == null
                ? b.beAnnotatedWithAnyOf(['Missing', 'Mark<List<Tipo>>'])
                : b.beAnnotatedWithAnyOf(['Missing', 'Mark<List<Tipo>>'], strictNullability: strict),
          ),
          (
            name: 'areAnnotatedWithAllOf / beAnnotatedWithAllOf',
            negative: false,
            select: (b, strict) => strict == null
                ? b.areAnnotatedWithAllOf(['Mark', 'Mark<List<Tipo>>'])
                : b.areAnnotatedWithAllOf(['Mark', 'Mark<List<Tipo>>'], strictNullability: strict),
            require: (b, strict) => strict == null
                ? b.beAnnotatedWithAllOf(['Mark', 'Mark<List<Tipo>>'])
                : b.beAnnotatedWithAllOf(['Mark', 'Mark<List<Tipo>>'], strictNullability: strict),
          ),
          (
            name: 'areAnnotatedWithNoneOf / beAnnotatedWithNoneOf',
            negative: true,
            select: (b, strict) => strict == null
                ? b.areAnnotatedWithNoneOf(['Missing', 'Mark<List<Tipo>>'])
                : b.areAnnotatedWithNoneOf(['Missing', 'Mark<List<Tipo>>'], strictNullability: strict),
            require: (b, strict) => strict == null
                ? b.beAnnotatedWithNoneOf(['Missing', 'Mark<List<Tipo>>'])
                : b.beAnnotatedWithNoneOf(['Missing', 'Mark<List<Tipo>>'], strictNullability: strict),
          ),
        ];
    for (final rule in cases) {
      for (final strict in <bool?>[null, true, false]) {
        test('${rule.name}, strictNullability=$strict', () {
          final matches = rule.negative ? strict == true : strict != true;
          final selected = rule
              .select(Heimdall.methods().that().haveName('tagged').and(), strict)
              .should()
              .haveName('tagged')
              .allowEmpty()
              .check(project);
          final checked = rule.require(Heimdall.methods().that().haveName('tagged').should(), strict).check(project);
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
            FilePredicateBuilder Function(FilePredicateBuilder, bool?) select,
            HeimdallRule<HeimdallSourceFile> Function(FileShouldBuilder, bool?) require,
          })
        >[
          (
            name: 'declareExtensionOn / declareExtensionOn',
            negative: false,
            select: (b, strict) =>
                strict == null ? b.declareExtensionOn('State<List<Tipo>>') : b.declareExtensionOn('State<List<Tipo>>', strictNullability: strict),
            require: (b, strict) =>
                strict == null ? b.declareExtensionOn('State<List<Tipo>>') : b.declareExtensionOn('State<List<Tipo>>', strictNullability: strict),
          ),
          (
            name: 'notDeclareExtensionOn / notDeclareExtensionOn',
            negative: true,
            select: (b, strict) => strict == null
                ? b.notDeclareExtensionOn('State<List<Tipo>>')
                : b.notDeclareExtensionOn('State<List<Tipo>>', strictNullability: strict),
            require: (b, strict) => strict == null
                ? b.notDeclareExtensionOn('State<List<Tipo>>')
                : b.notDeclareExtensionOn('State<List<Tipo>>', strictNullability: strict),
          ),
          (
            name: 'declareAnyExtensionOn / declareAnyExtensionOn',
            negative: false,
            select: (b, strict) => strict == null
                ? b.declareAnyExtensionOn(['Missing', 'State<List<Tipo>>'])
                : b.declareAnyExtensionOn(['Missing', 'State<List<Tipo>>'], strictNullability: strict),
            require: (b, strict) => strict == null
                ? b.declareAnyExtensionOn(['Missing', 'State<List<Tipo>>'])
                : b.declareAnyExtensionOn(['Missing', 'State<List<Tipo>>'], strictNullability: strict),
          ),
          (
            name: 'declareAllExtensionsOn / declareAllExtensionsOn',
            negative: false,
            select: (b, strict) => strict == null
                ? b.declareAllExtensionsOn(['State', 'State<List<Tipo>>'])
                : b.declareAllExtensionsOn(['State', 'State<List<Tipo>>'], strictNullability: strict),
            require: (b, strict) => strict == null
                ? b.declareAllExtensionsOn(['State', 'State<List<Tipo>>'])
                : b.declareAllExtensionsOn(['State', 'State<List<Tipo>>'], strictNullability: strict),
          ),
          (
            name: 'declareNoExtensionsOn / declareNoExtensionsOn',
            negative: true,
            select: (b, strict) => strict == null
                ? b.declareNoExtensionsOn(['Missing', 'State<List<Tipo>>'])
                : b.declareNoExtensionsOn(['Missing', 'State<List<Tipo>>'], strictNullability: strict),
            require: (b, strict) => strict == null
                ? b.declareNoExtensionsOn(['Missing', 'State<List<Tipo>>'])
                : b.declareNoExtensionsOn(['Missing', 'State<List<Tipo>>'], strictNullability: strict),
          ),
        ];
    for (final rule in cases) {
      for (final strict in <bool?>[null, true, false]) {
        test('${rule.name}, strictNullability=$strict', () {
          final matches = rule.negative ? strict == true : strict != true;
          final selected = rule
              .select(Heimdall.files().that().haveName('extensions.dart').and(), strict)
              .should()
              .haveName('extensions.dart')
              .allowEmpty()
              .check(project);
          final checked = rule.require(Heimdall.files().that().haveName('extensions.dart').should(), strict).check(project);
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
            FilePredicateBuilder Function(FilePredicateBuilder, bool?) select,
            HeimdallRule<HeimdallSourceFile> Function(FileShouldBuilder, bool?) require,
          })
        >[
          (
            name: 'callConstructorWithArguments / callConstructorWithArguments',
            negative: false,
            select: (b, strict) => strict == null
                ? b.callConstructorWithArguments('State<List<model.Tipo>>')
                : b.callConstructorWithArguments('State<List<model.Tipo>>', strictNullability: strict),
            require: (b, strict) => strict == null
                ? b.callConstructorWithArguments('State<List<model.Tipo>>')
                : b.callConstructorWithArguments('State<List<model.Tipo>>', strictNullability: strict),
          ),
          (
            name: 'notCallConstructorWithArguments / notCallConstructorWithArguments',
            negative: true,
            select: (b, strict) => strict == null
                ? b.notCallConstructorWithArguments('State<List<model.Tipo>>')
                : b.notCallConstructorWithArguments('State<List<model.Tipo>>', strictNullability: strict),
            require: (b, strict) => strict == null
                ? b.notCallConstructorWithArguments('State<List<model.Tipo>>')
                : b.notCallConstructorWithArguments('State<List<model.Tipo>>', strictNullability: strict),
          ),
          (
            name: 'callAnyConstructorWithArguments / callAnyConstructorWithArguments',
            negative: false,
            select: (b, strict) => strict == null
                ? b.callAnyConstructorWithArguments(['Missing', 'State<List<model.Tipo>>'])
                : b.callAnyConstructorWithArguments(['Missing', 'State<List<model.Tipo>>'], strictNullability: strict),
            require: (b, strict) => strict == null
                ? b.callAnyConstructorWithArguments(['Missing', 'State<List<model.Tipo>>'])
                : b.callAnyConstructorWithArguments(['Missing', 'State<List<model.Tipo>>'], strictNullability: strict),
          ),
          (
            name: 'callAllConstructorsWithArguments / callAllConstructorsWithArguments',
            negative: false,
            select: (b, strict) => strict == null
                ? b.callAllConstructorsWithArguments(['State', 'State<List<model.Tipo>>'])
                : b.callAllConstructorsWithArguments(['State', 'State<List<model.Tipo>>'], strictNullability: strict),
            require: (b, strict) => strict == null
                ? b.callAllConstructorsWithArguments(['State', 'State<List<model.Tipo>>'])
                : b.callAllConstructorsWithArguments(['State', 'State<List<model.Tipo>>'], strictNullability: strict),
          ),
          (
            name: 'callNoConstructorsWithArguments / callNoConstructorsWithArguments',
            negative: true,
            select: (b, strict) => strict == null
                ? b.callNoConstructorsWithArguments(['Missing', 'State<List<model.Tipo>>'])
                : b.callNoConstructorsWithArguments(['Missing', 'State<List<model.Tipo>>'], strictNullability: strict),
            require: (b, strict) => strict == null
                ? b.callNoConstructorsWithArguments(['Missing', 'State<List<model.Tipo>>'])
                : b.callNoConstructorsWithArguments(['Missing', 'State<List<model.Tipo>>'], strictNullability: strict),
          ),
        ];
    for (final rule in cases) {
      for (final strict in <bool?>[null, true, false]) {
        test('${rule.name}, strictNullability=$strict', () {
          final matches = rule.negative ? strict == true : strict != true;
          final selected = rule
              .select(Heimdall.files().that().haveName('calls.dart').and(), strict)
              .should()
              .haveName('calls.dart')
              .allowEmpty()
              .check(project);
          final checked = rule.require(Heimdall.files().that().haveName('calls.dart').should(), strict).check(project);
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
            MemberPredicateBuilder Function(MemberPredicateBuilder, bool?) select,
            HeimdallRule<HeimdallMember> Function(MemberShouldBuilder, bool?) require,
          })
        >[
          (
            name: 'callConstructorWithArguments / callConstructorWithArguments',
            negative: false,
            select: (b, strict) => strict == null
                ? b.callConstructorWithArguments('State<List<model.Tipo>>')
                : b.callConstructorWithArguments('State<List<model.Tipo>>', strictNullability: strict),
            require: (b, strict) => strict == null
                ? b.callConstructorWithArguments('State<List<model.Tipo>>')
                : b.callConstructorWithArguments('State<List<model.Tipo>>', strictNullability: strict),
          ),
          (
            name: 'notCallConstructorWithArguments / notCallConstructorWithArguments',
            negative: true,
            select: (b, strict) => strict == null
                ? b.notCallConstructorWithArguments('State<List<model.Tipo>>')
                : b.notCallConstructorWithArguments('State<List<model.Tipo>>', strictNullability: strict),
            require: (b, strict) => strict == null
                ? b.notCallConstructorWithArguments('State<List<model.Tipo>>')
                : b.notCallConstructorWithArguments('State<List<model.Tipo>>', strictNullability: strict),
          ),
          (
            name: 'callAnyConstructorWithArguments / callAnyConstructorWithArguments',
            negative: false,
            select: (b, strict) => strict == null
                ? b.callAnyConstructorWithArguments(['Missing', 'State<List<model.Tipo>>'])
                : b.callAnyConstructorWithArguments(['Missing', 'State<List<model.Tipo>>'], strictNullability: strict),
            require: (b, strict) => strict == null
                ? b.callAnyConstructorWithArguments(['Missing', 'State<List<model.Tipo>>'])
                : b.callAnyConstructorWithArguments(['Missing', 'State<List<model.Tipo>>'], strictNullability: strict),
          ),
          (
            name: 'callAllConstructorsWithArguments / callAllConstructorsWithArguments',
            negative: false,
            select: (b, strict) => strict == null
                ? b.callAllConstructorsWithArguments(['State', 'State<List<model.Tipo>>'])
                : b.callAllConstructorsWithArguments(['State', 'State<List<model.Tipo>>'], strictNullability: strict),
            require: (b, strict) => strict == null
                ? b.callAllConstructorsWithArguments(['State', 'State<List<model.Tipo>>'])
                : b.callAllConstructorsWithArguments(['State', 'State<List<model.Tipo>>'], strictNullability: strict),
          ),
          (
            name: 'callNoConstructorsWithArguments / callNoConstructorsWithArguments',
            negative: true,
            select: (b, strict) => strict == null
                ? b.callNoConstructorsWithArguments(['Missing', 'State<List<model.Tipo>>'])
                : b.callNoConstructorsWithArguments(['Missing', 'State<List<model.Tipo>>'], strictNullability: strict),
            require: (b, strict) => strict == null
                ? b.callNoConstructorsWithArguments(['Missing', 'State<List<model.Tipo>>'])
                : b.callNoConstructorsWithArguments(['Missing', 'State<List<model.Tipo>>'], strictNullability: strict),
          ),
        ];
    for (final rule in cases) {
      for (final strict in <bool?>[null, true, false]) {
        test('${rule.name}, strictNullability=$strict', () {
          final matches = rule.negative ? strict == true : strict != true;
          final selected = rule
              .select(Heimdall.methods().that().haveName('make').and(), strict)
              .should()
              .haveName('make')
              .allowEmpty()
              .check(project);
          final checked = rule.require(Heimdall.methods().that().haveName('make').should(), strict).check(project);
          expect(selected.checkedCount, matches ? 1 : 0);
          selected.assertNoFindings();
          expect(checked.checkedCount, 1);
          expect(checked.hasFindings, !matches);
        });
      }
    }
  });
}
