import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:test/test.dart';

import 'code_fixtures/type_resolution/local/types.dart' as native;

const _root = 'test/code_fixtures/type_resolution';
typedef _Select = ClassPredicateBuilder Function(String target, {TypeResolution resolution});
typedef _Require = HeimdallRule<HeimdallDeclaration> Function(String target, {TypeResolution resolution});

void main() {
  final local = const HeimdallFileImporter(useCache: false).importPath('$_root/local');
  final scope = const HeimdallFileImporter(useCache: false).importPath('$_root/scope');
  final invalid = const HeimdallFileImporter(useCache: false).importPath('$_root/invalid');
  final external = HeimdallFileImporter(
    useCache: false,
    referenceOptions: ReferenceImportOptions(packages: ['bloc', 'type_reference']),
  ).importPath('$_root/external/app');

  test('fixtures parse and Dart accepts the local declaration forms', () {
    for (final project in [local, scope, invalid, external]) {
      Heimdall.code().shouldParse().check(project).assertNoFindings();
    }
    expect(native.ViaSuperclass(), isA<native.B>());
    expect(native.ViaMixin(), isA<native.B>());
    expect(native.ViaRestricted(), isA<native.Base>());
    expect(native.UsesDeep(), isA<native.RootMixin>());
    expect(native.IntValue(), isA<native.ValueContract<num>>());
    expect(native.Combined(), isA<native.TaggedBehavior>());
    expect(native.Wrapped(1).compareTo(2), lessThan(0));
  });

  final families =
      <
        ({
          String kind,
          _Select Function(ClassPredicateBuilder) select,
          _Select Function(ClassPredicateBuilder) reject,
          _Require Function(ClassShouldBuilder) require,
          _Require Function(ClassShouldBuilder) prohibit,
          HeimdallPredicate<HeimdallDeclaration> Function(String, {TypeResolution resolution}) reusable,
        })
      >[
        (
          kind: 'extends',
          select: (b) => b.extend,
          reject: (b) => b.notExtend,
          require: (b) => b.extend,
          prohibit: (b) => b.notExtend,
          reusable: classExtends,
        ),
        (
          kind: 'implements',
          select: (b) => b.implement,
          reject: (b) => b.notImplement,
          require: (b) => b.implement,
          prohibit: (b) => b.notImplement,
          reusable: classImplements,
        ),
        (
          kind: 'with',
          select: (b) => b.applyMixin,
          reject: (b) => b.notApplyMixin,
          require: (b) => b.applyMixin,
          prohibit: (b) => b.notApplyMixin,
          reusable: classMixesIn,
        ),
      ];
  // Last two columns identify the eligible initial clause in each mode.
  // Empty strings mean that no specific relationship query may match.
  final cases = [
    (local, 'ViaSuperclass', 'C', 'extends', 'extends'),
    (local, 'ViaSuperclass', 'B', '', 'extends'),
    (local, 'ViaInterface', 'B', '', 'implements'),
    (local, 'ViaInterfaceExt', 'B', '', 'implements'),
    (local, 'ViaMixin', 'M', 'with', 'with'),
    (local, 'ViaMixin', 'B', '', 'with'),
    (local, 'InheritedInterface', 'B', '', 'extends'),
    (local, 'InheritedMixin', 'M', '', 'extends'),
    (local, 'Unrelated', 'B', '', ''),
    (local, 'B', 'B', '', ''),
    (local, 'B', 'Object', '', ''),
    (local, 'Leaf', 'Root<List<int>>', '', 'extends'),
    (local, 'Leaf', 'Root<List<num>>', '', ''),
    (local, 'Leaf', 'Root<List>', '', ''),
    (local, 'AliasLeaf', 'Middle<int>', 'extends', 'extends'),
    (local, 'AliasLeaf', 'Root<List<int>>', '', 'extends'),
    (local, 'AppliedAlias', 'C', 'extends', 'extends'),
    (local, 'AppliedAlias', 'M', 'with', 'with'),
    (local, 'UsesAlias', 'M', 'with', 'with'),
    (local, 'UsesDeep', 'RootMixin', '', 'with'),
    (local, 'InheritsDeep', 'RootMixin', '', 'extends'),
    (local, 'UsesFlexible', 'FlexibleRoot', '', 'with'),
    (local, 'ExtendsFlexible', 'FlexibleRoot', '', 'extends'),
    (local, 'ImplementsFlexible', 'FlexibleRoot', '', 'implements'),
    (local, 'ValidUse', 'Base', 'extends', 'extends'),
    (local, 'Restricted', 'Base', '', ''),
    (local, 'ViaRestricted', 'Base', '', ''),
    (local, 'Wrapped', 'Comparable<num>', 'implements', 'implements'),
    (local, 'Wrapped', 'int', '', ''),
    (local, 'IntValue', 'ValueMixin<int>', 'with', 'with'),
    (local, 'IntValue', 'ValueContract', '', 'with'),
    (local, 'IntValue', 'ValueContract<int>', '', 'with'),
    (local, 'IntValue', 'ValueContract<num>', '', ''),
    (local, 'IntValue', 'ValueContract<dynamic>', '', ''),
    (local, 'NumValue', 'ValueContract<num>', '', 'with'),
    (local, 'StringValue', 'ValueContract', '', 'with'),
    (local, 'StringValue', 'ValueContract<num>', '', ''),
    (local, 'NestedValue', 'ValueContract<List<int>>', '', 'with'),
    (local, 'NestedValue', 'ValueContract<List<num>>', '', ''),
    (local, 'NestedValue', 'ValueContract<List>', '', ''),
    (local, 'HasPair', 'Pair<num, String>', 'implements', 'implements'),
    (local, 'RecordChild', 'Root<(int, {String label})>', 'extends', 'extends'),
    (local, 'RecordChild', 'Root<(num, {String label})>', '', ''),
    (local, 'CallbackChild', 'Root<int Function(String)>', 'extends', 'extends'),
    (local, 'CallbackChild', 'Root<num Function(String)>', '', ''),
    (local, 'GenericCallbackChild', 'Root<U Function<U>(U)>', 'extends', 'extends'),
    (local, 'RecordLeaf', 'Root<(int,)>', '', 'extends'),
    (local, 'HasPair', 'Pair<String, num>', '', ''),
    (local, 'HasPair', 'Pair<num>', '', ''),
    (scope, 'Scoped', 'first.Root<second.Token>', '', 'extends'),
    (scope, 'Scoped', 'first.Root<first.Token>', '', ''),
    (scope, 'Scoped', 'second.Root<second.Token>', '', ''),
    (scope, 'Homonym', 'Root<int>', '', ''),
    (scope, 'Homonym', 'first.Root<int>', 'extends', 'extends'),
    (scope, 'Hidden', 'Root<int>', '', 'extends'),
    (scope, 'HiddenIterable', 'Iterable<int>', '', 'extends'),
    (scope, 'Ambiguous', 'Root<int>', '', ''),
    (invalid, 'Failed', 'Root', '', ''),
    (invalid, 'AliasSubject', 'Alias<int>', '', ''),
    (invalid, 'Alternative', 'Root<int>', 'implements', 'implements'),
    (invalid, 'MissingBranch', 'B', 'implements', 'implements'),
    (invalid, 'MissingOnly', 'Missing', '', ''),
    (invalid, 'SelfCycle', 'SelfCycle', '', ''),
    (invalid, 'Diamond', 'Root<int>', '', 'implements'),
    (external, 'NumberItems', 'Iterable<int>', '', 'extends'),
    (external, 'NumberItems', 'Iterable<num>', '', ''),
    (external, 'NumberList', 'Iterable<int>', '', 'extends'),
    (external, 'NumberMixin', 'ListMixin<int>', 'with', 'with'),
    (external, 'NumberMixin', 'Iterable<int>', '', 'with'),
    (external, 'ExternalMixinValue', 'ref.PackageMixin<int>', 'with', 'with'),
    (external, 'ExternalMixinValue', 'ref.PackageContract', '', 'with'),
    (external, 'ExternalMixinValue', 'ref.PackageContract<int>', '', 'with'),
    (external, 'ExternalMixinValue', 'ref.PackageContract<num>', '', ''),
    (external, 'ExternalAppliedAlias', 'ref.PackageRoot', '', 'with'),
    (external, 'CounterBloc', 'Bloc', '', 'extends'),
    (external, 'CounterBloc', 'Bloc<CounterEvent, int>', '', 'extends'),
    (external, 'CounterBloc', 'Bloc<CounterEvent, String>', '', ''),
    (external, 'CounterBloc', 'BlocBase<int>', '', 'extends'),
    (external, 'FastCounterBloc', 'BlocBase<int>', '', 'extends'),
    (external, 'FastIntCounterBloc', 'Bloc<int, int>', '', 'extends'),
    (external, 'SpecialCounterCubit', 'BlocBase<num>', '', ''),
    (external, 'SpecialCounterCubit', 'BlocBase', '', 'extends'),
    (external, 'CounterBloc', 'BlocEventSink<CounterEvent>', '', 'extends'),
    (external, 'DirectBloc', 'Bloc<CounterEvent, int>', 'extends', 'extends'),
    (external, 'PrefixedBloc', 'ref.Bloc<CounterEvent, core.int>', 'extends', 'extends'),
    (external, 'PrefixedBloc', 'ref.BlocBase<core.int>', '', 'extends'),
    (external, 'Homonym', 'Bloc', '', ''),
    (external, 'HiddenBloc', 'BlocBase<int>', '', 'extends'),
    (external, 'HiddenBloc', 'BlocBase<String>', '', ''),
    (external, 'RestrictedCubit', 'BlocBase<int>', '', 'extends'),
    (external, 'CustomCubit', 'BlocBase<int>', '', 'extends'),
    (external, 'InterfaceCubit', 'UnrelatedCubit', 'extends', 'extends'),
    (external, 'InterfaceCubit', 'BlocBase<int>', '', 'implements'),
    (external, 'MixedCubit', 'UnrelatedCubit', 'extends', 'extends'),
    (external, 'MixedCubit', 'BlocBase<int>', '', 'with'),
    (external, 'DerivedCubit', 'BlocBase<int>', '', 'extends'),
    (external, 'DerivedCubit', 'MixedCubit', 'extends', 'extends'),
    (external, 'PackageMiddle', 'ref.Parent<List<int>>', '', 'extends'),
    (external, 'PackageInterface', 'ref.Parent<List<int>>', '', 'implements'),
    (external, 'PrimaryVersion', 'ref.FirstVersion', '', 'extends'),
    (external, 'NestedVersion', 'ref.SecondVersion', '', ''),
    (external, 'NestedVersion', 'ref.FirstVersion', '', 'extends'),
    (external, 'MissingPackage', 'Unavailable', '', ''),
  ];
  for (final family in families) {
    for (final (project, subject, target, direct, hierarchy) in cases) {
      // These expectations compare resolved identities, including expanded aliases.
      for (final resolution in [TypeResolution.direct, TypeResolution.hierarchy]) {
        test('${family.kind}: $subject -> $target ($resolution)', () {
          final matches = family.kind == (resolution == TypeResolution.direct ? direct : hierarchy);
          final declaration = project.typeDeclarations.singleWhere((item) => item.name == subject);
          ClassPredicateBuilder builder() => Heimdall.classes().that().haveTypeName(subject);
          final report = family.require(builder().should())(target, resolution: resolution).check(project);
          expect(report.checkedCount, 1);
          expect(report.findings.isEmpty, matches);
          expect(family.prohibit(builder().should())(target, resolution: resolution).check(project).findings.isEmpty, !matches);
          expect(family.select(builder())(target, resolution: resolution).should().predicate.test(declaration, project), matches);
          expect(family.reject(builder())(target, resolution: resolution).should().predicate.test(declaration, project), !matches);
          expect(family.reusable(target, resolution: resolution).test(declaration, project), matches);
          if (resolution == TypeResolution.direct) {
            expect(family.require(builder().should())(target).check(project).findings.isEmpty, matches);
            expect(family.select(builder())(target).should().predicate.test(declaration, project), matches);
          }
        });
      }
    }
  }
  for (final (project, subject, target, matches) in [
    (local, 'B', 'B', true),
    (local, 'B', 'Object', true),
    (local, 'ViaSuperclass', 'B', true),
    (local, 'ViaInterface', 'B', true),
    (local, 'ViaMixin', 'B', true),
    (local, 'InheritedInterface', 'B', true),
    (local, 'InheritedMixin', 'M', true),
    (local, 'Unrelated', 'B', false),
    (local, 'Restricted', 'Base', true),
    (local, 'ViaRestricted', 'Base', true),
    (local, 'UsesDeep', 'RootMixin', true),
    (local, 'InheritsDeep', 'RootMixin', true),
    (local, 'IntValue', 'ValueContract<num>', true),
    (local, 'StringValue', 'ValueContract<num>', false),
    (local, 'NumValue', 'ValueContract<num>', true),
    (local, 'StringValue', 'ValueContract', true),
    (local, 'Wrapped', 'int', false),
    (local, 'Wrapped', 'Comparable<num>', true),
    (scope, 'Scoped', 'first.Root<second.Token>', true),
    (scope, 'Homonym', 'Root', false),
    (scope, 'Hidden', 'Root', true),
    (scope, 'HiddenIterable', 'Iterable<num>', true),
    (scope, 'Ambiguous', 'Root<int>', false),
    (invalid, 'Alternative', 'Root<int>', true),
    (invalid, 'Failed', 'Root', false),
    (invalid, 'AliasSubject', 'Root', false),
    (invalid, 'Diamond', 'Root<int>', true),
    (external, 'NumberItems', 'Iterable<num>', true),
    (external, 'NumberItems', 'Iterable<String>', false),
    (external, 'NumberList', 'Iterable<num>', true),
    (external, 'InheritedNumbers', 'Iterable', true),
    (external, 'NumberMixin', 'Iterable<num>', true),
    (external, 'ExternalMixinValue', 'ref.PackageContract<num>', true),
    (external, 'ExternalMixinValue', 'ref.PackageContract<String>', false),
    (external, 'ExternalAppliedAlias', 'ref.PackageRoot', true),
    (external, 'CounterBloc', 'Bloc<CounterEvent, int>', true),
    (external, 'CounterBloc', 'Bloc<CounterEvent, String>', false),
    (external, 'CounterBloc', 'BlocBase<int>', true),
    (external, 'FastCounterBloc', 'Bloc', true),
    (external, 'FastCounterBloc', 'Bloc<CounterEvent, int>', true),
    (external, 'FastCounterBloc', 'BlocBase', true),
    (external, 'FastIntCounterBloc', 'Bloc<int, int>', true),
    (external, 'FastIntCounterBloc', 'Bloc<int, String>', false),
    (external, 'FastIntCounterBloc', 'BlocBase<int>', true),
    (external, 'FastIntCounterBloc', 'BlocBase<Missing>', false),
    (external, 'CounterCubit', 'BlocBase', true),
    (external, 'SameFileCubit', 'BlocBase', true),
    (external, 'SpecialCounterCubit', 'Cubit', true),
    (external, 'SpecialCounterCubit', 'BlocBase', true),
    (external, 'SpecialCounterCubit', 'BlocBase<num>', true),
    (external, 'SpecialCounterCubit', 'BlocBase<String>', false),
    (external, 'SpecialCounterCubit', 'BlocBase<int>?', false),
    (external, 'SpecialCounterCubit', 'missing.BlocBase', false),
    (external, 'InheritedPrefixedBloc', 'BlocBase<int>', true),
    (external, 'PrefixedBloc', 'BlocBase', true),
    (external, 'ShadowedCubit', 'Cubit', false),
    (external, 'RestrictedCubit', 'BlocBase', true),
    (external, 'CounterBloc', 'BlocEventSink<CounterEvent>', true),
    (external, 'PrefixedBloc', 'ref.BlocBase<core.int>', true),
    (external, 'Homonym', 'Bloc', false),
    (external, 'HiddenBloc', 'BlocBase<int>', true),
    (external, 'HiddenBloc', 'BlocBase<String>', false),
    (external, 'CustomCubit', 'BlocBase', true),
    (external, 'InterfaceCubit', 'BlocBase', true),
    (external, 'MixedCubit', 'BlocBase', true),
    (external, 'DerivedCubit', 'BlocBase', true),
    (external, 'UnrelatedCubit', 'BlocBase', false),
    (external, 'NestedVersion', 'ref.SecondVersion', false),
    (external, 'NestedVersion', 'ref.FirstVersion', true),
  ]) {
    test('assignability: $subject -> $target', () {
      ClassPredicateBuilder builder() => Heimdall.classes().that().haveTypeName(subject);
      final declaration = project.typeDeclarations.singleWhere((item) => item.name == subject);
      final report = builder().should().beAssignableTo(target).check(project);
      expect(report.checkedCount, 1);
      expect(report.findings.isEmpty, matches);
      expect(builder().should().notBeAssignableTo(target).check(project).findings.isEmpty, !matches);
      expect(builder().and().areAssignableTo(target).should().predicate.test(declaration, project), matches);
      expect(builder().and().areNotAssignableTo(target).should().predicate.test(declaration, project), !matches);
      expect(classAssignableTo(target).test(declaration, project), matches);
    });
  }
  test('enum clauses and named extensions preserve their own semantics', () {
    Heimdall.classes().that().haveTypeName('MixedEnum').should().implement('C').check(local).assertNoFindings();
    Heimdall.classes()
        .that()
        .haveTypeName('MixedEnum')
        .should()
        .applyMixin('B', resolution: TypeResolution.hierarchy)
        .check(local)
        .assertNoFindings();
    final extension = local.declarations.singleWhere((item) => item.name == 'NamedExtension');
    expect(classAssignableTo('Object').test(extension, local), isFalse);
  });
  test('multiple edges and repeated evaluations retain independent bindings', () {
    for (var repeat = 0; repeat < 3; repeat++) {
      Heimdall.classes()
          .that()
          .haveTypeName('Combined')
          .should()
          .applyMixinAllOf(['SharedBehavior', 'TaggedBehavior'])
          .check(local)
          .assertNoFindings();
      Heimdall.classes()
          .that()
          .haveTypeName('Diamond')
          .should()
          .implementAllOf(
            ['Root<String>', 'Root<int>'],
            resolution: TypeResolution.hierarchy,
          )
          .check(invalid)
          .assertNoFindings();
    }
  });
  test('field assignability terminates expanding cycles and still searches sibling branches', () {
    for (final (field, target, matches) in [
      ('failure', 'Root<int>', false),
      ('alias', 'Root<int>', false),
      ('alias', 'Alias<int>', false),
      ('alternative', 'Root<int>', true),
      ('diamond', 'Root<int>', true),
      ('diamond', 'Root<String>', true),
      ('diamond', 'Root<bool>', false),
    ]) {
      final report = Heimdall.fields().that().haveName(field).should().haveDeclaredFieldTypeAssignableTo(target).check(invalid);
      expect(report.checkedCount, 1);
      expect(report.findings.isEmpty, matches, reason: '$field -> $target');
    }
  });
  for (final (marker, field, method) in [
    ('directMarker', 'customCubit', 'acceptCustom'),
    ('interfaceMarker', 'interfaceCubit', 'acceptInterface'),
    ('mixinMarker', 'mixedCubit', 'acceptMixin'),
  ]) {
    test('member owner, field and parameter follow the same hierarchy for $field', () {
      const targets = ['BlocBase', 'BlocBase<int>', 'BlocBase<num>'];
      final owner = Heimdall.methods()
          .that()
          .haveName(marker)
          .and()
          .areDeclaredInClassesAssignableTo('BlocBase')
          .should()
          .beDeclaredInClassesAssignableToAllOf(targets)
          .check(external);
      final fields = Heimdall.fields()
          .that()
          .haveName(field)
          .and()
          .haveDeclaredFieldTypeAssignableTo('BlocBase')
          .should()
          .haveDeclaredFieldTypeAssignableToAllOf(targets)
          .check(external);
      final parameters = Heimdall.methods()
          .that()
          .haveName(method)
          .and()
          .receiveParameterAssignableTo('BlocBase')
          .should()
          .receiveParameterAssignableToAllOf(targets)
          .check(external);
      for (final report in [owner, fields, parameters]) {
        expect(report.checkedCount, 1, reason: report.description);
        report.assertNoFindings();
      }
      Heimdall.fields().that().haveName(field).should().notHaveDeclaredFieldTypeAssignableTo('BlocBase<String>').check(external).assertNoFindings();
      Heimdall.methods().that().haveName(method).should().notReceiveParameterAssignableTo('BlocBase<String>').check(external).assertNoFindings();
    });
  }
  test('class and member patterns require the initial clause and then follow mixed ancestors', () {
    final derived = Heimdall.classes()
        .that()
        .haveTypeName('DerivedCubit')
        .and()
        .extendTypeNameStartingWith('BlocBase', resolution: TypeResolution.hierarchy)
        .should()
        .extendTypeNameEndingWith('BlocBase', resolution: TypeResolution.hierarchy)
        .and()
        .notImplementTypeNameEndingWith('BlocBase', resolution: TypeResolution.hierarchy)
        .and()
        .notApplyMixinTypeNameEndingWith('BlocBase', resolution: TypeResolution.hierarchy)
        .check(external);
    final mixed = Heimdall.classes()
        .that()
        .haveTypeName('MixedCubit')
        .should()
        .applyMixinTypeNameEndingWith('BlocBase', resolution: TypeResolution.hierarchy)
        .and()
        .notExtendTypeNameEndingWith('BlocBase', resolution: TypeResolution.hierarchy)
        .and()
        .notImplementTypeNameEndingWith('BlocBase', resolution: TypeResolution.hierarchy)
        .check(external);
    final implemented = Heimdall.classes()
        .that()
        .haveTypeName('InterfaceCubit')
        .should()
        .implementTypeNameEndingWith('BlocBase', resolution: TypeResolution.hierarchy)
        .and()
        .notExtendTypeNameEndingWith('BlocBase', resolution: TypeResolution.hierarchy)
        .and()
        .notApplyMixinTypeNameEndingWith('BlocBase', resolution: TypeResolution.hierarchy)
        .check(external);
    final owner = Heimdall.methods()
        .that()
        .haveName('derivedMarker')
        .and()
        .areDeclaredInClassesThatExtendTypeNameEndingWith('BlocBase', resolution: TypeResolution.hierarchy)
        .should()
        .notBeDeclaredInClassesThatApplyMixinTypeNameEndingWith('BlocBase', resolution: TypeResolution.hierarchy)
        .and()
        .notBeDeclaredInClassesThatImplementTypeNameEndingWith('BlocBase', resolution: TypeResolution.hierarchy)
        .check(external);
    for (final report in [derived, mixed, implemented, owner]) {
      expect(report.checkedCount, 1, reason: report.description);
      report.assertNoFindings();
    }
  });
  test('class, file and member parameters and method returns use the same scoped targets', () {
    const targets = ['BlocBase', 'BlocBase<int>', 'BlocBase<num>'];
    const incompatible = ['BlocBase<String>', 'UnknownCubit'];
    final classes = Heimdall.classes()
        .that()
        .haveTypeName('CubitConsumer')
        .and()
        .receiveParameterAssignableToAnyOf(['Missing', 'BlocBase'], allowDynamicDowncast: false)
        .should()
        .receiveParameterAssignableToAllOf(targets, allowDynamicDowncast: false)
        .and()
        .receiveParameterAssignableToNoneOf(incompatible)
        .and()
        .notReceiveParameterTypeName('BlocBase')
        .check(external);
    final files = Heimdall.files()
        .that()
        .haveName('entry.dart')
        .and()
        .receiveParameterAssignableToAllOf(targets)
        .should()
        .receiveParameterAssignableToAnyOf(['Missing', 'BlocBase<int>'])
        .and()
        .receiveParameterAssignableToNoneOf(incompatible)
        .and()
        .notReceiveParameterTypeName('BlocBase')
        .check(external);
    final members = Heimdall.methods()
        .that()
        .haveName('acceptInterface')
        .and()
        .receiveParameterAssignableTo('BlocBase')
        .should()
        .receiveParameterAssignableToAllOf(targets)
        .check(external);
    for (final report in [classes, files, members]) {
      expect(report.checkedCount, 1, reason: report.description);
      report.assertNoFindings();
    }
    for (final name in ['createDerived', 'createInferred']) {
      final report = Heimdall.methods()
          .that()
          .haveName(name)
          .and()
          .areDeclaredInClassesAssignableTo('CubitConsumer')
          .and()
          .haveReturnTypeAssignableToAnyOf(['Missing', 'BlocBase'], allowDynamicDowncast: false)
          .should()
          .haveReturnTypeAssignableToAllOf(targets, allowDynamicDowncast: false)
          .and()
          .haveReturnTypeAssignableToNoneOf(incompatible)
          .and()
          .notHaveReturnType('BlocBase')
          .check(external);
      expect(report.checkedCount, 1, reason: name);
      report.assertNoFindings();
    }
    final prohibited = Heimdall.files().that().haveName('entry.dart').should().notReceiveParameterAssignableTo('BlocBase').check(external);
    expect(prohibited.checkedCount, 1);
    expect(prohibited.findings.single.line, 3);
    Heimdall.methods().that().haveName('createUnrelated').should().notHaveReturnTypeAssignableTo('BlocBase').check(external).assertNoFindings();
  });
  test('dynamic downcasts and Never cannot satisfy an unknown query target', () {
    for (final name in ['createDynamic', 'fail']) {
      final report = Heimdall.methods()
          .that()
          .haveName(name)
          .should()
          .haveReturnTypeAssignableTo('MixedCubit')
          .and()
          .notHaveReturnTypeAssignableTo('MissingCubit')
          .and()
          .notHaveReturnTypeAssignableTo('CubitFactory<Missing>')
          .check(external);
      expect(report.checkedCount, 1);
      report.assertNoFindings();
    }
    Heimdall.methods()
        .that()
        .haveName('createDynamic')
        .should()
        .notHaveReturnTypeAssignableTo('MixedCubit', allowDynamicDowncast: false)
        .check(external)
        .assertNoFindings();
  });
  test('only the owner needs the initial extends edge before with and implements', () {
    const hierarchy = TypeResolution.hierarchy;
    final derived = Heimdall.methods().that().haveName('derivedMarker').should();
    derived.beDeclaredInClassesThatExtend('BlocBase', resolution: hierarchy).check(external).assertNoFindings();
    derived.notBeDeclaredInClassesThatImplement('BlocBase', resolution: hierarchy).check(external).assertNoFindings();
    derived.notBeDeclaredInClassesThatApplyMixin('BlocBase', resolution: hierarchy).check(external).assertNoFindings();
  });
  test('constructor field formals and type parameter bounds preserve inherited targets', () {
    Heimdall.constructors()
        .that()
        .areDeclaredInClassesThat(classAssignableTo('CubitConsumer'))
        .should()
        .receiveParameterAssignableTo('BlocBase<int>')
        .check(external)
        .assertNoFindings();
    Heimdall.methods().that().haveName('acceptBound').should().receiveParameterAssignableTo('BlocBase<int>').check(external).assertNoFindings();
  });
  test('a similar name or a missing permission cannot establish a member relationship', () {
    final disabled = const HeimdallFileImporter(useCache: false).importPath('$_root/external/app/lib');
    Heimdall.classes()
        .that()
        .haveTypeName('DerivedCubit')
        .should()
        .notBeAssignableToTypeNameEndingWith('BlocBase')
        .check(disabled)
        .assertNoFindings();
    Heimdall.classes().that().haveTypeName('CubitConsumer').should().notReceiveParameterAssignableTo('BlocBase').check(disabled).assertNoFindings();
    Heimdall.files().that().haveName('entry.dart').should().notReceiveParameterAssignableTo('BlocBase').check(disabled).assertNoFindings();
    Heimdall.methods().that().haveName('createDerived').should().notHaveReturnTypeAssignableTo('BlocBase').check(disabled).assertNoFindings();
    for (final (project, field, method) in [(external, 'unrelatedCubit', 'acceptUnrelated'), (disabled, 'mixedCubit', 'acceptMixin')]) {
      Heimdall.fields().that().haveName(field).should().notHaveDeclaredFieldTypeAssignableTo('BlocBase').check(project).assertNoFindings();
      Heimdall.methods().that().haveName(method).should().notReceiveParameterAssignableTo('BlocBase').check(project).assertNoFindings();
    }
  });
  test('show and hide filter imported names without changing resolved supertypes', () {
    for (final (subject, parent) in [('HiddenBloc', 'Bloc'), ('RestrictedCubit', 'Cubit')]) {
      final declaration = external.typeDeclarations.singleWhere((item) => item.name == subject);
      expect(external.referenceTypes.visible(declaration.node, parent), hasLength(1));
      expect(external.referenceTypes.visible(declaration.node, 'BlocBase'), isEmpty);
      final report = Heimdall.classes()
          .that()
          .haveTypeName(subject)
          .and()
          .areAssignableTo('BlocBase')
          .should()
          .beAssignableTo('BlocBase<int>')
          .check(external);
      expect(report.checkedCount, 1);
      report.assertNoFindings();
    }
  });
  test('disabled and partial external permissions cannot establish forbidden paths', () {
    for (final options in [
      const ReferenceImportOptions.none(),
      ReferenceImportOptions(sdkLibraries: ['dart:collection']),
      ReferenceImportOptions(packageLibraries: ['package:bloc/bloc.dart']),
      ReferenceImportOptions(packages: ['type_reference']),
    ]) {
      final project = HeimdallFileImporter(useCache: false, referenceOptions: options).importPath('$_root/external/app');
      for (final (subject, target) in [
        ('CounterBloc', 'BlocBase<int>'),
        ('PrefixedBloc', 'ref.BlocBase<core.int>'),
        ('FastCounterBloc', 'Bloc'),
        ('FastCounterBloc', 'BlocBase'),
        ('SpecialCounterCubit', 'BlocBase'),
        ('HiddenBloc', 'BlocBase<int>'),
        ('RestrictedCubit', 'BlocBase<int>'),
      ]) {
        final builder = Heimdall.classes().that().haveTypeName(subject);
        builder.should().notExtend(target, resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
        builder.should().notBeAssignableTo(target).check(project).assertNoFindings();
      }
    }
  });
  test('issue 13 only requires the package of a type argument when the query uses it', () {
    HeimdallProject load(List<String> packages) => HeimdallFileImporter(
      useCache: false,
      referenceOptions: ReferenceImportOptions(packages: packages),
    ).importPath('$_root/external/app');
    ClassPredicateBuilder cubit() => Heimdall.classes().that().haveTypeName('VersionCubit');

    final blocOnly = load(['bloc']);
    final both = load(['bloc', 'type_reference']);
    for (final project in [blocOnly, both]) {
      final report = cubit()
          .and()
          .areAssignableTo('BlocBase')
          .should()
          .beAssignableTo('BlocBase', fromPackage: 'bloc')
          .and()
          .extend('Cubit')
          .and()
          .extend('BlocBase', resolution: TypeResolution.hierarchy)
          .check(project);
      expect(report.checkedCount, 1);
      report.assertNoFindings();
    }

    final versionFiles = both.externalPackages['type_reference']!.files;
    expect(versionFiles, isEmpty);
    const target = 'BlocBase<ref.VersionType>';
    cubit().should().notBeAssignableTo(target).and().notExtend(target, resolution: TypeResolution.hierarchy).check(blocOnly).assertNoFindings();
    cubit().should().beAssignableTo(target).and().extend(target, resolution: TypeResolution.hierarchy).check(both).assertNoFindings();
    expect(versionFiles, isNotEmpty);

    // Bloc<Event, State> only passes State to BlocBase.
    Heimdall.classes()
        .that()
        .haveTypeName('VersionEventBloc')
        .should()
        .beAssignableToAllOf(['BlocBase<int>', 'IntStateBloc'])
        .and()
        .extend('IntStateBloc', resolution: TypeResolution.hierarchy)
        .and()
        .notBeAssignableTo('BlocBase<String>')
        .check(blocOnly)
        .assertNoFindings();
  });
  test('issue 13 resolves inherited targets only through permitted package sources', () {
    for (final (options, allowed) in [
      (const ReferenceImportOptions.defaults(), false),
      (ReferenceImportOptions(packages: ['bloc']), true),
      (ReferenceImportOptions(packageLibraries: ['package:bloc/bloc.dart', 'package:bloc/src/cubit.dart']), false),
      (ReferenceImportOptions(packageLibraries: ['package:bloc/bloc.dart', 'package:bloc/src/cubit.dart', 'package:bloc/src/bloc.dart']), true),
    ]) {
      final project = HeimdallFileImporter(useCache: false, referenceOptions: options).importPath('$_root/external/app/lib');
      final bloc = Heimdall.classes().that().haveTypeName('FastIntCounterBloc');
      final method = Heimdall.methods().that().haveName('increment');
      bloc.should().notBeAssignableTo('MisspelledBase').check(project).assertNoFindings();
      Heimdall.classes().that().haveTypeName('InheritedPrefixedBloc').should().notBeAssignableTo('BlocBase').check(project).assertNoFindings();
      if (allowed) {
        bloc.should().beAssignableToAllOf(['Bloc', 'BlocBase<int>']).check(project).assertNoFindings();
        bloc.and().areAssignableTo('BlocBase');
        method.and().areDeclaredInClassesAssignableTo('BlocBase');
      } else {
        bloc.should().beAssignableToNoneOf(['Bloc', 'BlocBase<int>']).check(project).assertNoFindings();
        bloc.and().areNotAssignableTo('BlocBase');
        method.and().areNotDeclaredInClassesAssignableTo('BlocBase');
      }
      final classes = bloc.should().bePublic().check(project);
      final methods = method.should().bePublic().check(project);
      expect(classes.checkedCount, 1);
      expect(methods.checkedCount, 1);
      classes.assertNoFindings();
      methods.assertNoFindings();
      expect(project.classDeclarations.any((item) => item.name == 'BlocBase'), isFalse);
    }
  });
  test('consulted declarations never increase validation subjects', () {
    final count = external.classDeclarations.length;
    Heimdall.classes()
        .that()
        .haveTypeName('CounterBloc')
        .should()
        .extend('BlocBase<int>', resolution: TypeResolution.hierarchy)
        .check(external)
        .assertNoFindings();
    expect(external.classDeclarations, hasLength(count));
    expect(external.classDeclarations.any((item) => item.name == 'BlocBase'), isFalse);
  });
}
