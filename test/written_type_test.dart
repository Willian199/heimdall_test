import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  const textual = TypeResolution.textual;
  final project = const HeimdallFileImporter(
    useCache: false,
    referenceOptions: ReferenceImportOptions.none(),
  ).importPath('test/code_fixtures/type_resolution/textual');
  ClassPredicateBuilder type(String name) => Heimdall.classes().that().haveTypeName(name);
  RegExp exact(String spelling) => RegExp('^${RegExp.escape(spelling)}\$');

  test('textual queries distinguish omitted and explicit return types in both directions', () {
    Heimdall.code().shouldParse().check(project).assertNoFindings();
    const implicit = 'Base<Function(int)>';
    const explicit = 'Base<dynamic Function(int)>';
    for (final (owner, written, other) in [('ImplicitReturn', implicit, explicit), ('ExplicitReturn', explicit, implicit)]) {
      type(owner).should().extend(written, resolution: textual).check(project).assertNoFindings();
      type(owner).should().notExtend(other, resolution: textual).check(project).assertNoFindings();
    }
  });

  test('patterns see the written callback and never insert dynamic', () {
    final selected = Heimdall.classes()
        .that()
        .extendTypeNameMatching(exact('Base<Function(int)>'), resolution: textual)
        .should()
        .haveTypeName('ImplicitReturn')
        .check(project);
    expect(selected.checkedCount, 1);
    selected.assertNoFindings();
    type('ImplicitReturn').should().notExtendTypeNameMatching(RegExp('dynamic'), resolution: textual).check(project).assertNoFindings();
    type('Interface').should().implementTypeNameStartingWith('Base<Function(', resolution: textual).check(project).assertNoFindings();
    type('Mixed').should().applyMixinTypeNameEndingWith('Function(int x)>', resolution: textual).check(project).assertNoFindings();
  });

  test('exact matches preserve positional names and ignore formatting and comments', () {
    for (final owner in ['PositionalLabel', 'Spaced']) {
      type(owner).should().extend('Base< int Function( int x ) >', resolution: textual).check(project).assertNoFindings();
      type(owner)
          .should()
          .extendNoneOf(['Base<int Function(int)>', 'Base<int Function(int y)>', 'Base<int Function(intx)>'], resolution: textual)
          .check(project)
          .assertNoFindings();
    }
    type(
      'PositionalLabel',
    ).should().extendTypeNameMatching(exact('Base<int Function(int x)>'), resolution: textual).check(project).assertNoFindings();
  });

  test('patterns can omit the outer prefix while retaining arguments and nested prefixes', () {
    final app = const HeimdallFileImporter(
      useCache: false,
      referenceOptions: ReferenceImportOptions.none(),
    ).importPath('test/code_fixtures/type_resolution/external/app/lib');
    type('PrefixedBloc')
        .should()
        .extendTypeNameMatchingAllOf([
          exact('ref.Bloc<CounterEvent, core.int>'),
          exact('Bloc<CounterEvent, core.int>'),
          exact('Bloc'),
        ], resolution: textual)
        .check(app)
        .assertNoFindings();
    type('PrefixedBloc').should().notExtendTypeNameMatching(exact('Bloc<CounterEvent, int>'), resolution: textual).check(app).assertNoFindings();
  });

  for (final (owner, written, reordered) in [
    ('NamedRecord', 'Base<({String id, int index})>', 'Base<({int index, String id})>'),
    ('NamedCallback', 'Base<int Function({required String id, required int index})>', 'Base<int Function({required int index, required String id})>'),
  ]) {
    test('textual matching preserves the written order in $owner', () {
      type(owner).should().extend(written, resolution: textual).check(project).assertNoFindings();
      type(owner).should().notExtend(reordered, resolution: textual).check(project).assertNoFindings();
      type(owner).should().extendTypeNameMatching(exact(written), resolution: textual).check(project).assertNoFindings();
      type(owner).should().notExtendTypeNameMatching(exact(reordered), resolution: textual).check(project).assertNoFindings();
    });
  }

  test('nullability markers apply independently without erasing labels', () {
    type('Nested')
        .should()
        .extendAllOf([
          'Base<({int count, void Function(String value) callback})>',
          'Base<({int? count, void Function(String? value)! callback})!>!',
        ], resolution: textual)
        .check(project)
        .assertNoFindings();
    type('Nested')
        .should()
        .extendNoneOf([
          'Base<({int! count, void Function(String value) callback})>',
          'Base<({int count, void Function(String! value) callback})>',
          'Base<({int count, void Function(String value)? callback})>',
          'Base<({int count, void Function(String other) callback})>',
          'Base<({int count!, void Function(String value) callback})>',
          'Base<({int count, void Function(String value!) callback})>',
        ], resolution: textual)
        .check(project)
        .assertNoFindings();
  });
}
