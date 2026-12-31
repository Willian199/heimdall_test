import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:test/test.dart';

const _root = 'test/code_fixtures/type_resolution';
const TypeResolution _text = TypeResolution.textual;
const TypeResolution _hierarchy = TypeResolution.hierarchy;

void main() {
  const offline = HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions.none());
  final app = offline.importPath('$_root/external/app/lib');
  final local = offline.importPath('$_root/local');
  final invalid = offline.importPath('$_root/invalid');
  final enabled = HeimdallFileImporter(
    useCache: false,
    referenceOptions: ReferenceImportOptions(packages: ['bloc', 'type_reference']),
  ).importPath('$_root/external/app/lib');

  ClassPredicateBuilder type(String name) => Heimdall.classes().that().haveTypeName(name);
  MemberPredicateBuilder method(String name) => Heimdall.methods().that().haveName(name);

  test('the written clause can select and validate unavailable types offline', () {
    final selected = Heimdall.classes().that().extend('Unavailable', resolution: _text).should().haveTypeName('MissingPackage').check(app);
    expect(selected.checkedCount, 1);
    selected.assertNoFindings();
    final counter = type('CounterCubit');
    counter.should().extendAllOf(['Cubit', 'Cubit< int >'], resolution: _text).check(app).assertNoFindings();
    counter.should().extendNoneOf(['BlocBase', 'Cubit<dynamic>', 'Cubit<num>'], resolution: _text).check(app).assertNoFindings();
    expect(counter.should().notExtend('Cubit', resolution: _text).check(app).hasFindings, isTrue);
    counter.should().notImplement('Cubit', resolution: _text).check(app).assertNoFindings();
    counter.should().notApplyMixin('Cubit', resolution: _text).check(app).assertNoFindings();
    expect(app.externalPackages, isEmpty);
  });

  test('only the outer prefix and outer argument list can be omitted', () {
    final prefixed = type('PrefixedBloc');
    prefixed.should().extendAllOf(['Bloc', 'ref.Bloc', 'Bloc<CounterEvent, core.int>'], resolution: _text).check(app).assertNoFindings();
    prefixed
        .should()
        .extendNoneOf(['other.Bloc', 'Bloc<CounterEvent, int>', 'Bloc<core.int, CounterEvent>'], resolution: _text)
        .check(app)
        .assertNoFindings();
    type('Middle').should().extend('Root<List<T>>', resolution: _text).check(local).assertNoFindings();
    type('Middle').should().notExtend('Root<List>', resolution: _text).check(local).assertNoFindings();
    type('RecordChild').should().extend('Root<(int!, {String label})>', resolution: _text).check(local).assertNoFindings();
    type('CallbackChild').should().notExtend('Root<int Function(String?)>', resolution: _text).check(local).assertNoFindings();
    type('GenericCallbackChild').should().extend('Root<T Function<T>(T)>', resolution: _text).check(local).assertNoFindings();
  });

  test('written aliases, mixins, interfaces and named applications keep their initial syntax', () {
    type('AliasLeaf').should().extend('Alias<int>', resolution: _text).check(local).assertNoFindings();
    type('AliasLeaf').should().notExtend('Middle<int>', resolution: _text).check(local).assertNoFindings();
    type('AppliedAlias').should().extend('C', resolution: _text).check(local).assertNoFindings();
    type('AppliedAlias').should().applyMixin('M', resolution: _text).check(local).assertNoFindings();
    type('UsesAlias').should().notApplyMixin('M', resolution: _text).check(local).assertNoFindings();
    type('ExternalInferred').should().applyMixin('Inferred', resolution: _text).check(app).assertNoFindings();
    type('ExternalInferred').should().notApplyMixin('Inferred<ref.Token>', resolution: _text).check(app).assertNoFindings();
    type('MissingBranch').should().implementAllOf(['Missing', 'B'], resolution: _text).check(invalid).assertNoFindings();
    type('Unrelated').should().notExtend('Object', resolution: _text).check(local).assertNoFindings();
    type('Restricted').should().notImplement('Base', resolution: _text).check(local).assertNoFindings();
  });

  test('package filters use the alias declaration in direct mode and its target in hierarchy mode', () {
    final prefixed = type('PrefixedBloc');
    prefixed.should().extend('ref.Bloc', fromPackage: 'bloc').check(enabled).assertNoFindings();
    prefixed.should().notExtend('ref.Bloc', fromPackage: 'type_reference').check(enabled).assertNoFindings();
    prefixed.should().notExtend('Bloc', resolution: _hierarchy, fromPackage: 'bloc').check(enabled).assertNoFindings();
    type('ExternalAppliedAlias')
        .should()
        .applyMixin('BehaviorAlias', fromPackage: 'type_resolution_app')
        .and()
        .notApplyMixin('BehaviorAlias', fromPackage: 'type_reference')
        .and()
        .applyMixin('BehaviorAlias', resolution: _hierarchy, fromPackage: 'type_reference')
        .and()
        .notApplyMixin('BehaviorAlias', resolution: _hierarchy, fromPackage: 'type_resolution_app')
        .check(enabled)
        .assertNoFindings();
    type('DerivedCubit').should().extend('MixedCubit', fromPackage: 'type_resolution_app').check(enabled).assertNoFindings();
    type(
      'DerivedCubit',
    ).should().extend('BlocBase<int>', resolution: _hierarchy, fromPackage: 'bloc').check(enabled).assertNoFindings();
    type('DerivedCubit').should().notExtend('BlocBase', resolution: _hierarchy, fromPackage: 'type_resolution_app').check(enabled).assertNoFindings();
    final failure = type('CounterCubit').should().extend('Cubit', fromPackage: 'other').check(enabled);
    expect(failure.findings.single.message, contains('from package other'));
  });

  test('pattern rules default to textual matching and accept the same filters on both DSL sides', () {
    final selected = type(
      'CounterCubit',
    ).and().extendTypeNameEndingWith('ubit').should().extendTypeNameMatching(RegExp(r'^Cubit$')).check(app);
    expect(selected.checkedCount, 1);
    selected.assertNoFindings();
    type('DerivedCubit').should().extendTypeNameEndingWith('BlocBase', resolution: _hierarchy, fromPackage: 'bloc').check(enabled).assertNoFindings();
    type('DerivedCubit').should().notExtendTypeNameEndingWith('BlocBase', resolution: TypeResolution.direct).check(enabled).assertNoFindings();
    type(
      'InterfaceCubit',
    ).should().implementTypeNameStartingWithAnyOf(['Bloc'], resolution: _hierarchy, fromPackage: 'bloc').check(enabled).assertNoFindings();
    type(
          'MixedCubit',
        )
        .should()
        .applyMixinTypeNameMatchingNoneOf([RegExp('BlocBase')], resolution: _hierarchy, fromPackage: 'type_reference')
        .check(enabled)
        .assertNoFindings();
    type(
      'MixedCubit',
    ).should().applyMixinTypeNameMatchingAllOf([RegExp('BlocBase')], resolution: _hierarchy, fromPackage: 'bloc').check(enabled).assertNoFindings();
  });

  test('owner adapters and reusable predicates forward both options', () {
    method('directMarker').should().beDeclaredInClassesThatExtendAnyOf(['Cubit'], resolution: _text).check(app).assertNoFindings();
    method('interfaceMarker')
        .and()
        .areDeclaredInClassesThatImplement('BlocBase', resolution: _hierarchy, fromPackage: 'bloc')
        .should()
        .beDeclaredInClassesThatImplementTypeNameEndingWith('Base', resolution: _hierarchy, fromPackage: 'bloc')
        .check(enabled)
        .assertNoFindings();
    method('mixinMarker')
        .and()
        .areDeclaredInClassesThatApplyMixinTypeNameMatchingAnyOf([RegExp('BlocBase')], resolution: _hierarchy, fromPackage: 'bloc')
        .should()
        .notBeDeclaredInClassesThatApplyMixin('BlocBase', resolution: _hierarchy, fromPackage: 'other')
        .check(enabled)
        .assertNoFindings();
    method('derivedMarker')
        .should()
        .beDeclaredInClassesThatExtendAllOf(['Cubit', 'BlocBase'], resolution: _hierarchy, fromPackage: 'bloc')
        .check(enabled)
        .assertNoFindings();
    final owner = enabled.typeDeclarations.singleWhere((element) => element.name == 'CounterCubit');
    expect(classExtends('Cubit', fromPackage: 'bloc').test(owner, enabled), isTrue);
    expect(classExtends('Cubit', fromPackage: 'other').test(owner, enabled), isFalse);
  });

  test('incompatible or malformed package filters fail when constructing a rule', () {
    expect(() => type('User').should().extend('X', resolution: _text, fromPackage: 'foo'), throwsArgumentError);
    expect(() => Heimdall.classes().that().implementAnyOf(['X'], resolution: _text, fromPackage: 'foo'), throwsArgumentError);
    expect(
      () => method('f').should().beDeclaredInClassesThatApplyMixinTypeNameMatching(RegExp('X'), fromPackage: 'foo'),
      throwsArgumentError,
    );
    for (final package in ['', 'package:foo/foo.dart', 'dart:core', ' bad']) {
      expect(() => classExtends('X', fromPackage: package), throwsArgumentError);
    }
  });
}
