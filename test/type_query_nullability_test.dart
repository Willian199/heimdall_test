import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:test/test.dart';

import 'code_fixtures/type_resolution/query_nullability/types.dart' as native;

void main() {
  final project = const HeimdallFileImporter(
    useCache: false,
    referenceOptions: ReferenceImportOptions.none(),
  ).importPath('test/code_fixtures/type_resolution/query_nullability');
  ClassPredicateBuilder type(String name) => Heimdall.classes().that().haveTypeName(name);
  MemberPredicateBuilder field(String name) => Heimdall.fields().that().haveName(name);

  test('the compiler accepts the nullable relationships and legacy mixin inference', () {
    expect(native.ExtendsNullable(), isA<native.Root<native.Marker?>>());
    expect(native.LegacyMixinUse(), isA<native.Contract<native.Marker>>());
    expect(native.GenericLegacyMixinUse(), isA<native.Contract<native.Marker>>());
    expect(native.WrappedLegacyMixinUse(), isA<native.Contract<native.Marker>>());
  });

  for (final (family, plain, nullable) in [
    ('extends', 'ExtendsPlain', 'ExtendsNullable'),
    ('implements', 'ImplementsPlain', 'ImplementsNullable'),
    ('mixins', 'MixesPlain', 'MixesNullable'),
  ]) {
    for (final resolution in TypeResolution.values) {
      for (final suffix in ['', '?', '!']) {
        test('$family forwards $resolution and the nested $suffix constraint', () {
          for (final owner in [plain, nullable]) {
            final matches = suffix.isEmpty || (owner == nullable ? suffix == '?' : suffix == '!');
            final declaration = project.declarations.singleWhere((item) => item.name == owner);
            final target = '${family == 'mixins' ? 'M' : 'Root'}<Marker$suffix>';
            expect(TypeAssignability.hasRelationship(declaration.node, target, project, relationship: family, resolution: resolution), matches);
            final result = switch (family) {
              'extends' => type(owner).should().extend(target, resolution: resolution).check(project),
              'implements' => type(owner).should().implement(target, resolution: resolution).check(project),
              _ => type(owner).should().applyMixin(target, resolution: resolution).check(project),
            };
            expect(result.findings.isEmpty, matches, reason: '$owner -> $target');
          }
        });
      }
    }
  }

  test('outer markers keep the mandatory initial clause and runtime types are non-nullable', () {
    type('ExtendsPlain').should().extend('Root!').check(project).assertNoFindings();
    type('ExtendsPlain').should().notExtend('Root?').check(project).assertNoFindings();
    type('ImplementsPlain').should().implement('Root!').check(project).assertNoFindings();
    type('ImplementsPlain').should().notImplement('Root?').check(project).assertNoFindings();
    type('NoClause').should().notExtend('Root!', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    type('ExtendsNullable').should().beAssignableTo('Root<Marker?>!').check(project).assertNoFindings();
    type('ExtendsNullable').should().notBeAssignableTo('Root<Marker?>?').check(project).assertNoFindings();
  });

  test('hierarchy navigation preserves nested markers independently of the initial edge', () {
    type('IndirectNullable').should().notExtend('Root<Marker?>').check(project).assertNoFindings();
    type('IndirectNullable').should().extend('Root<Marker?>', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    type('IndirectNullable').should().notExtend('Root<Marker!>', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    type('MixesNullable').should().applyMixin('Root<Marker?>', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    type('MixesNullable').should().notImplement('Root<Marker?>', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
  });

  for (final (name, nullable) in [('plain', false), ('nullable', true), ('child', false), ('nullableChild', true), ('alias', true)]) {
    for (final suffix in ['', '?', '!']) {
      test('field $name applies assignability query Marker$suffix', () {
        final matches = suffix.isEmpty || (nullable ? suffix == '?' : suffix == '!');
        expect(field(name).should().haveDeclaredFieldTypeAssignableTo('Marker$suffix').check(project).findings.isEmpty, matches);
        expect(field(name).should().notHaveDeclaredFieldTypeAssignableTo('Marker$suffix').check(project).findings.isEmpty, !matches);
        expect(
          field(name).and().haveDeclaredFieldTypeAssignableTo('Marker$suffix').should().haveName(name).allowEmpty().check(project).checkedCount,
          matches ? 1 : 0,
        );
      });
    }
  }

  test('nested arguments, aliases, generic bounds and multiple argument positions keep their own constraints', () {
    type('AliasArgument')
        .should()
        .extend('Root<MaybeMarker>')
        .and()
        .notExtend('Root<Marker?>')
        .and()
        .extend('Root<Marker?>', resolution: TypeResolution.hierarchy)
        .and()
        .notExtend('Root<Marker!>', resolution: TypeResolution.hierarchy)
        .check(project)
        .assertNoFindings();
    type('ExtendsPlain').should().extend('Wrapped<Identity<Marker!>>', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    type('ExtendsNullable').should().extend('Wrapped<Identity<Marker?>>', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    type('Nested').should().extend('Root<Root<Marker?>!>').check(project).assertNoFindings();
    type('Nested').should().notExtend('Root<Root<Marker!>>').check(project).assertNoFindings();
    type('Multiple').should().implement('Pair<Marker?, Other!>').check(project).assertNoFindings();
    type('Multiple').should().notImplement('Pair<Marker!, Other?>').check(project).assertNoFindings();
    type('Generic').should().extend('Root<T?>').check(project).assertNoFindings();
    type('Generic').should().notExtend('Root<T!>').check(project).assertNoFindings();
    type('Bounded').should().extend('Root<T!>').check(project).assertNoFindings();
    type('Bounded').should().notExtend('Root<T?>').check(project).assertNoFindings();
    field('aliasRoot').should().haveDeclaredFieldTypeAssignableTo('Wrapped<Marker?>?').check(project).assertNoFindings();
    field('aliasRoot').should().notHaveDeclaredFieldTypeAssignableTo('Wrapped<Marker?>!').check(project).assertNoFindings();
  });

  test('record and function components support nullability markers', () {
    type('CallbackOwner').should().extend('Root<Marker! Function(Marker?)>').check(project).assertNoFindings();
    type('CallbackOwner').should().notExtend('Root<Marker? Function(Marker!)>').check(project).assertNoFindings();
    type('RecordOwner').should().extend('Root<(Marker?, Other!)>').check(project).assertNoFindings();
    type('RecordOwner').should().notExtend('Root<(Marker!, Other)>').check(project).assertNoFindings();
    field('callback').should().haveDeclaredFieldTypeAssignableTo('Marker! Function(Marker?)').check(project).assertNoFindings();
    field('callback').should().notHaveDeclaredFieldTypeAssignableTo('Marker Function(Marker!)').check(project).assertNoFindings();
    field('record').should().haveDeclaredFieldTypeAssignableTo('(Marker?, Other!)').check(project).assertNoFindings();
  });

  test('list variants, predicates, negation, disjunction and owner adapters forward markers', () {
    type('ExtendsNullable').should().extendAnyOf(['Root<Marker!>', 'Root<Marker?>']).check(project).assertNoFindings();
    type('ExtendsNullable').should().extendAllOf(['Root<Marker>', 'Root<Marker?>']).check(project).assertNoFindings();
    type('ExtendsNullable').should().extendNoneOf(['Root<Other>', 'Root<Marker!>']).check(project).assertNoFindings();
    type('ExtendsNullable').and().extend('Root<Marker?>').should().bePublic().check(project).assertNoFindings();
    type('ExtendsNullable').should().extend('Root<Marker!>').or().extend('Root<Marker?>').check(project).assertNoFindings();
    Heimdall.methods()
        .that()
        .haveName('marker')
        .and()
        .areDeclaredInClassesThatExtend('Root<Marker?>')
        .should()
        .beDeclaredInClassesThatExtend('Root<Marker?>')
        .check(project)
        .assertNoFindings();
    Heimdall.methods().that().haveName('receiveNullable').should().receiveParameterAssignableTo('Marker?').check(project).assertNoFindings();
    Heimdall.methods().that().haveName('receiveNullable').should().notReceiveParameterAssignableTo('Marker!').check(project).assertNoFindings();
  });

  for (final owner in ['LegacyMixinUse', 'GenericLegacyMixinUse', 'WrappedLegacyMixinUse']) {
    test('$owner infers marker arguments from legacy callbacks', () {
      type(owner).should().applyMixin('CallbackMixin<Marker!>').check(project).assertNoFindings();
      type(owner).should().notApplyMixin('CallbackMixin<Marker?>').check(project).assertNoFindings();
      type(owner).should().beAssignableTo('Contract<Marker!>').check(project).assertNoFindings();
    });
  }

  test('scope identity and cyclic legacy-alias rejection remain intact', () {
    type('ScopedMixin').should().applyMixin('dep.CallbackMixin<dep.Token!>').check(project).assertNoFindings();
    type('ScopedMixin').should().notApplyMixin('dep.CallbackMixin<Token!>').check(project).assertNoFindings();
    type('ScopedNullable').should().extend('dep.Root<dep.Token?>').check(project).assertNoFindings();
    type('ScopedNullable').should().notExtend('dep.Root<Token?>').check(project).assertNoFindings();
    type('RecursiveMixinUse').should().notApplyMixin('CallbackMixin<Marker!>').check(project).assertNoFindings();
    type('RecursiveMixinUse').should().notBeAssignableTo('Contract<Marker>').check(project).assertNoFindings();
  });

  for (final malformed in ['Root<Marker!? >', 'Root<Marker!!>', 'Root<Marker!']) {
    test('malformed query $malformed cannot match', () {
      type('ExtendsPlain').should().notExtend(malformed).check(project).assertNoFindings();
    });
  }

  test('source-side FutureOr compatibility respects query markers and normalized bottom types', () {
    final sdk = HeimdallFileImporter(
      useCache: false,
      referenceOptions: ReferenceImportOptions(sdkLibraries: ['dart:core', 'dart:async']),
    ).importPath('test/code_fixtures/type_resolution/query_nullability');
    field('nullableUnion').should().haveDeclaredFieldTypeAssignableTo('Object').check(sdk).assertNoFindings();
    field('nullableUnion').should().haveDeclaredFieldTypeAssignableTo('Object?').check(sdk).assertNoFindings();
    field('nullableUnion').should().notHaveDeclaredFieldTypeAssignableTo('Object!').check(sdk).assertNoFindings();
    field('nonNullableUnion').should().haveDeclaredFieldTypeAssignableTo('Object!').check(sdk).assertNoFindings();
    field('nonNullableUnion').should().notHaveDeclaredFieldTypeAssignableTo('Object?').check(sdk).assertNoFindings();
    field('bottomUnion').should().haveDeclaredFieldTypeAssignableTo('Future<Never!>!').check(sdk).assertNoFindings();
    field('nullableBottomUnion').should().haveDeclaredFieldTypeAssignableTo('Future<Never?>?').check(sdk).assertNoFindings();
    field('nullableBottomUnion').should().notHaveDeclaredFieldTypeAssignableTo('Future<Never?>!').check(sdk).assertNoFindings();
    field('dynamicUnion').should().haveDeclaredFieldTypeAssignableTo('Marker').check(sdk).assertNoFindings();
    field('dynamicUnion').should().notHaveDeclaredFieldTypeAssignableTo('Marker', allowDynamicDowncast: false).check(sdk).assertNoFindings();
    field('outerNullableUnion').should().haveDeclaredFieldTypeAssignableTo('FutureOr<Marker!>?').check(sdk).assertNoFindings();
    field('outerNullableUnion').should().notHaveDeclaredFieldTypeAssignableTo('FutureOr<Marker?>?').check(sdk).assertNoFindings();
    field('outerNullableUnion').should().notHaveDeclaredFieldTypeAssignableTo('FutureOr<Marker!>!').check(sdk).assertNoFindings();
    field('nullableUnion').should().haveDeclaredFieldTypeAssignableTo('FutureOr<Marker?>?').check(sdk).assertNoFindings();
    field('nullableUnion').should().notHaveDeclaredFieldTypeAssignableTo('FutureOr<Marker!>?').check(sdk).assertNoFindings();
    field('rawUnion').should().beNullable().check(sdk).assertNoFindings();
    field('rawUnion').should().haveDeclaredFieldTypeAssignableTo('FutureOr?', allowDynamicDowncast: false).check(sdk).assertNoFindings();
    field('rawUnion').should().notHaveDeclaredFieldTypeAssignableTo('Object!', allowDynamicDowncast: false).check(sdk).assertNoFindings();
    field('rawUnion').should().notHaveDeclaredFieldTypeAssignableTo('Marker', allowDynamicDowncast: false).check(sdk).assertNoFindings();
    final outer = sdk.members.singleWhere((member) => member.name == 'outerNullableUnion');
    expect(
      TypeAssignability.isAssignableTypeUse(sdk.staticTypes.field(outer)!, TypeUse.parse(text: 'FutureOr<Marker>', source: outer.owner.node), sdk),
      isFalse,
    );
    final source = sdk.members.singleWhere((member) => member.name == 'nullableUnion');
    expect(
      TypeAssignability.isAssignableTypeUse(sdk.staticTypes.field(source)!, TypeUse.parse(text: 'Object', source: source.owner.node), sdk),
      isFalse,
    );
  });
}
