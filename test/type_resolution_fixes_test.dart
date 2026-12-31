import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

import 'code_fixtures/type_resolution/review_fixes/types.dart' as native;

void main() {
  final project = const HeimdallFileImporter(
    useCache: false,
    referenceOptions: ReferenceImportOptions.none(),
  ).importPath('test/code_fixtures/type_resolution/review_fixes');
  ClassPredicateBuilder type(String name) => Heimdall.classes().that().haveTypeName(name);

  test('Dart confirms inferred mixin arguments and equivalent legacy aliases', () {
    expect(native.InferredUse(), isA<native.Contract<native.Marker>>());
    expect(native.MultipleUse(), isA<native.Contract<native.Box<native.Marker>>>());
    expect(native.RecordUse(), isA<native.Contract<native.Marker>>());
    expect(native.genericParent(native.Generic<native.Marker>()), isA<native.Root<native.Marker>>());
    expect(native.LegacyOwner(), isA<native.Root<native.Modern>>());
    expect(native.LegacyGenericOwner(), isA<native.Root<native.ModernGeneric<native.Marker>>>());
    expect(native.HigherOrderOwner(), isA<native.Root<native.ModernHigherOrder>>());
    expect(native.NamedCallbackOwner(), isA<native.Root<native.ModernNamed>>());
    expect(native.DefaultUse(), isA<native.Contract<native.Marker>>());
    expect(native.PartialUse(), isA<native.Contract<native.Marker>>());
  });

  for (final (owner, mixin, argument) in [
    ('InferredUse', 'Inferred', 'Marker'),
    ('GenericUse', 'Inferred', 'T'),
    ('NamedUse', 'Inferred', 'Marker'),
    ('RecordUse', 'RecordInferred', 'Marker'),
  ]) {
    test('$owner retains inferred mixin arguments in direct, hierarchy and assignability queries', () {
      type(owner).should().applyMixin('$mixin<$argument>').check(project).assertNoFindings();
      type(owner).should().applyMixin('Contract<$argument>', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
      type(owner).should().beAssignableTo('Contract<$argument>').check(project).assertNoFindings();
      type(owner).should().notApplyMixin('Contract<dynamic>', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
      type(owner).should().notBeAssignableTo('Contract<Other>').check(project).assertNoFindings();
      type(owner).should().notImplement('Contract<$argument>', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    });
  }

  test('later inferred mixins use the preceding applications and retain nested arguments', () {
    type('MultipleUse').should().applyMixinAllOf(['First<Marker>', 'Second<Marker>']).check(project).assertNoFindings();
    type('MultipleUse').should().applyMixin('Contract<Box<Marker>>', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    type('MultipleUse').should().beAssignableTo('Contract<Box<Marker>>').check(project).assertNoFindings();
    type('MultipleUse').should().notApplyMixin('Contract<Box<Other>>', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
  });

  test('declaration assignability starts with its own type parameters', () {
    type('Generic').should().beAssignableTo('Generic<T>').check(project).assertNoFindings();
    type('Generic').should().beAssignableTo('Root<T>').check(project).assertNoFindings();
    type('Generic').should().notBeAssignableTo('Root<Other>').check(project).assertNoFindings();
    type('Generic').and().areAssignableTo('Root<T>').should().bePublic().check(project).assertNoFindings();
  });

  for (final (owner, equivalent, incompatible) in [
    ('LegacyOwner', 'Modern', 'ModernGeneric<Other>'),
    ('ModernOwner', 'Legacy', 'LegacyGeneric<Other>'),
    ('LegacyGenericOwner', 'ModernGeneric<Marker>', 'ModernGeneric<Other>'),
    ('ModernGenericOwner', 'LegacyGeneric<Marker>', 'LegacyGeneric<Other>'),
    ('HigherOrderOwner', 'ModernHigherOrder', 'ModernGeneric<Other>'),
    ('NamedCallbackOwner', 'ModernNamed', 'ModernGeneric<Other>'),
  ]) {
    test('$owner expands legacy function aliases in relationship and assignability queries', () {
      type(owner).should().notExtend('Root<$equivalent>').check(project).assertNoFindings();
      type(owner).should().extend('Root<$equivalent>', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
      type(owner).should().beAssignableTo('Root<$equivalent>').check(project).assertNoFindings();
      type(owner).should().notExtend('Root<$incompatible>', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
      type(owner).should().notBeAssignableTo('Root<$incompatible>').check(project).assertNoFindings();
    });
  }

  test('inferred mixin arguments and legacy function components keep their defining scopes', () {
    type('ScopedMixin').should().applyMixin('dep.Inferred<dep.Token>').check(project).assertNoFindings();
    type('ScopedMixin').should().applyMixin('dep.Contract<dep.Token>', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    type('ScopedMixin').should().notApplyMixin('dep.Contract<Token>', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    type('ScopedAlias').should().extend('dep.Root<dep.Legacy>').check(project).assertNoFindings();
    type(
      'ScopedAlias',
    ).should().extend('dep.Root<dep.Token Function(dep.Token)>', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    type('ScopedAlias').should().beAssignableTo('dep.Root<dep.Token Function(dep.Token)>').check(project).assertNoFindings();
    type('ScopedAlias').should().notExtend('dep.Root<Token Function(Token)>', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    type('ScopedAlias').should().notBeAssignableTo('dep.Root<Token Function(Token)>').check(project).assertNoFindings();
  });

  test('substitutions survive concrete descendants of generic declarations and inferred mixins', () {
    type('GenericLeaf').should().beAssignableTo('Root<Marker>').check(project).assertNoFindings();
    type('GenericMixinLeaf').should().beAssignableTo('Contract<Marker>').check(project).assertNoFindings();
    type('GenericMixinLeaf').should().extend('Contract<Marker>', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    type('GenericMixinLeaf').should().notBeAssignableTo('Contract<Other>').check(project).assertNoFindings();
  });

  test('recursive legacy aliases cannot establish a relationship', () {
    type('RecursiveOwner').should().notExtend('Root<Modern>').check(project).assertNoFindings();
    type('RecursiveOwner').should().notBeAssignableTo('Root<Modern>').check(project).assertNoFindings();
    type('RecursiveOwner').should().notBeAssignableTo('Root<dynamic>').check(project).assertNoFindings();
  });

  test('mixin inference retains forward defaults and bounds that depend on inferred parameters', () {
    type('DefaultUse').should().applyMixin('ForwardDefault<Marker, Marker>').check(project).assertNoFindings();
    type('DefaultUse').should().applyMixin('Contract<Marker>', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
    type('DefaultUse').should().beAssignableTo('Contract<Marker>').check(project).assertNoFindings();
    type('PartialUse').should().applyMixin('PartialDefault<Marker, Marker>').check(project).assertNoFindings();
    type('PartialUse').should().beAssignableTo('Contract<Marker>').check(project).assertNoFindings();
    type('PartialUse').should().notApplyMixin('Contract<dynamic>', resolution: TypeResolution.hierarchy).check(project).assertNoFindings();
  });

  test('external inferred mixins and legacy aliases use their package scopes', () {
    final external = HeimdallFileImporter(
      useCache: false,
      referenceOptions: ReferenceImportOptions(sdkLibraries: const [], packages: ['type_reference']),
    ).importPath('test/code_fixtures/type_resolution/external/app');
    type('ExternalInferred').should().applyMixin('ref.Inferred<ref.Token>').check(external).assertNoFindings();
    type('ExternalInferred').should().applyMixin('ref.Contract<ref.Token>', resolution: TypeResolution.hierarchy).check(external).assertNoFindings();
    type('ExternalInferred').should().notApplyMixin('ref.Contract<dynamic>', resolution: TypeResolution.hierarchy).check(external).assertNoFindings();
    type('ExternalInferred').should().beAssignableTo('ref.Contract<ref.Token>').check(external).assertNoFindings();
    type('ExternalLegacy').should().extend('ref.Root<ref.Legacy>').check(external).assertNoFindings();
    type(
      'ExternalLegacy',
    ).should().extend('ref.Root<ref.Token Function(ref.Token)>', resolution: TypeResolution.hierarchy).check(external).assertNoFindings();
    type('ExternalLegacy').should().beAssignableTo('ref.Root<ref.Token Function(ref.Token)>').check(external).assertNoFindings();
    type(
      'ExternalLegacy',
    ).should().notExtend('ref.Root<Token Function(Token)>', resolution: TypeResolution.hierarchy).check(external).assertNoFindings();
  });
}
