import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  const importer = HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions.none());
  const root = 'test/code_fixtures/type_resolution/local';
  final project = importer.importPath(root);

  test('member lookup order preserves mixin precedence and all written parent kinds', () {
    final snapshot = importer.importPath('test/code_fixtures/mapper_refactoring/lookup_metadata');
    expect(snapshot.parseErrors, isEmpty);
    const cases = [
      (
        name: 'Child',
        written: ['Base', 'FirstMixin', 'LastMixin', 'FirstInterface', 'SecondInterface'],
        lookup: ['LastMixin', 'FirstMixin', 'Base', 'FirstInterface', 'SecondInterface'],
      ),
      (
        name: 'Applied',
        written: ['Base', 'FirstMixin', 'LastMixin', 'FirstInterface', 'SecondInterface'],
        lookup: ['LastMixin', 'FirstMixin', 'Base', 'FirstInterface', 'SecondInterface'],
      ),
      (
        name: 'Constrained',
        written: ['Base', 'Child', 'FirstInterface', 'SecondInterface'],
        lookup: ['Base', 'Child', 'FirstInterface', 'SecondInterface'],
      ),
      (
        name: 'Choice',
        written: ['FirstMixin', 'LastMixin', 'FirstInterface', 'SecondInterface'],
        lookup: ['LastMixin', 'FirstMixin', 'FirstInterface', 'SecondInterface'],
      ),
      (name: 'Wrapper', written: ['FirstInterface', 'SecondInterface'], lookup: ['FirstInterface', 'SecondInterface']),
      (name: 'Values', written: <String>[], lookup: <String>[]),
      (name: 'Empty', written: <String>[], lookup: <String>[]),
      (name: 'topLevelFunction', written: <String>[], lookup: <String>[]),
      (name: 'topLevelVariable', written: <String>[], lookup: <String>[]),
      (name: 'Alias', written: <String>[], lookup: <String>[]),
    ];

    for (final entry in cases) {
      final declaration = snapshot.declarations.singleWhere((declaration) => declaration.name == entry.name);
      final parents = declaration.memberLookupParentTypes;
      expect(declaration.declaredParentTypes.map((parent) => parent.toSource()), entry.written, reason: entry.name);
      expect(parents.map((parent) => parent.toSource()), entry.lookup, reason: entry.name);
      expect(parents, orderedEquals(declaration.node.memberLookupParentTypes.map(same)));
      expect(parents.every((parent) => declaration.declaredParentTypes.any((written) => identical(parent, written))), isTrue);
      expect(declaration.memberLookupParentTypes, same(parents));
      expect(parents.clear, throwsUnsupportedError);
    }
  });

  test('instance names include accessors and field variables but exclude static and inherited members', () {
    final snapshot = importer.importPath('test/code_fixtures/mapper_refactoring/lookup_metadata');
    const cases = {
      'Child': {'first', 'second', '_private', 'value', 'getterOnly', 'setterOnly', 'method', '+'},
      'Applied': <String>{},
      'Constrained': {'mixinMethod'},
      'Choice': {'enumMethod'},
      'Values': {'extensionValue'},
      'Wrapper': {'wrappedValue'},
      'Empty': <String>{},
      'topLevelFunction': <String>{},
      'topLevelVariable': <String>{},
      'Alias': <String>{},
    };

    for (final entry in cases.entries) {
      final declaration = snapshot.declarations.singleWhere((declaration) => declaration.name == entry.key);
      final names = declaration.instanceMemberNames;
      expect(names, entry.value, reason: entry.key);
      expect(names, declaration.node.instanceMemberNames);
      expect(declaration.instanceMemberNames, same(names));
      expect(names.clear, throwsUnsupportedError);
      expect(() => names.add('extra'), throwsUnsupportedError);
    }
  });

  test('declaration type metadata preserves written order across declaration kinds', () {
    const cases = [
      (name: 'Pair', parameters: ['A', 'B'], parents: <String>[]),
      (name: 'Middle', parameters: ['T'], parents: ['Root<List<T>>']),
      (name: 'Alias', parameters: ['T'], parents: <String>[]),
      (name: 'AppliedAlias', parameters: <String>[], parents: ['C', 'M']),
      (name: 'Restricted', parameters: <String>[], parents: ['Base']),
      (name: 'MixedEnum', parameters: <String>[], parents: ['M', 'C']),
      (name: 'Wrapped', parameters: <String>[], parents: ['Comparable<num>']),
      (name: 'NamedExtension', parameters: <String>[], parents: <String>[]),
    ];

    for (final entry in cases) {
      final declaration = project.declarations.singleWhere((declaration) => declaration.name == entry.name);

      expect(declaration.declaredTypeParameters.map((parameter) => parameter.name.lexeme), entry.parameters, reason: entry.name);
      expect(declaration.declaredParentTypes.map((parent) => parent.toSource()), entry.parents, reason: entry.name);
    }
  });

  test('declaration type metadata is immutable and retains original AST nodes', () {
    for (final declaration in project.declarations) {
      final parameters = declaration.declaredTypeParameters;
      final parents = declaration.declaredParentTypes;
      final lookupParents = declaration.memberLookupParentTypes;
      final names = declaration.instanceMemberNames;

      expect(declaration.declaredTypeParameters, same(parameters));
      expect(declaration.declaredParentTypes, same(parents));
      expect(parameters, orderedEquals(declaration.node.declaredTypeParameters.map(same)));
      expect(parents, orderedEquals(declaration.node.declaredParentTypes.map(same)));
      expect(parameters.clear, throwsUnsupportedError);
      expect(parents.clear, throwsUnsupportedError);
      expect(declaration.memberLookupParentTypes, same(lookupParents));
      expect(declaration.instanceMemberNames, same(names));
      expect(lookupParents, orderedEquals(declaration.node.memberLookupParentTypes.map(same)));
      expect(lookupParents.clear, throwsUnsupportedError);
      expect(names.clear, throwsUnsupportedError);
    }

    final first = project.declarations.singleWhere((declaration) => declaration.name == 'Middle');
    final second = importer.importPath(root).declarations.singleWhere((declaration) => declaration.name == 'Middle');

    expect(second.declaredTypeParameters, isNot(same(first.declaredTypeParameters)));
    expect(second.declaredParentTypes, isNot(same(first.declaredParentTypes)));
    expect(second.memberLookupParentTypes, isNot(same(first.memberLookupParentTypes)));
    expect(second.instanceMemberNames, isNot(same(first.instanceMemberNames)));
    expect(second.declaredTypeParameters.single, isNot(same(first.declaredTypeParameters.single)));
    expect(second.declaredParentTypes.single, isNot(same(first.declaredParentTypes.single)));
  });

  test('local and imported type references reuse their canonical declaration metadata', () {
    final snapshot = importer.importPath('test/code_fixtures/dynamic_signatures/mixin_inference/matrix');
    final owner = snapshot.declarations.singleWhere((declaration) => declaration.name == 'TypedOverrides');

    for (final name in ['TypedOverrides', 'StoreBase']) {
      final reference = snapshot.referenceTypes.visible(owner.node, name).single;
      final model = snapshot.declarationOf(reference.declaration);

      expect(reference.model, same(model));
      expect(reference.declaredTypeParameters, same(model.declaredTypeParameters));
      expect(reference.declaredParentTypes, same(model.declaredParentTypes));
      _expectCanonicalMemberMetadata(reference, model);
    }
  });

  test('consultation types reuse model metadata while standalone syntax remains supported', () {
    final snapshot = const HeimdallFileImporter(useCache: false).importPath(root);
    final library = snapshot.referenceLibraries.library('dart:core')!;
    final reference = snapshot.referenceTypes.inLibrary(library, 'List').single;
    final model = snapshot.declarationOf(reference.declaration);

    expect(reference.model, same(model));
    expect(reference.declaredTypeParameters, same(model.declaredTypeParameters));
    expect(reference.declaredParentTypes, same(model.declaredParentTypes));
    _expectCanonicalMemberMetadata(reference, model);
    expect(reference.declaredTypeParameters.single.name.lexeme, 'E');

    final syntaxOnly = ReferenceTypeDeclaration(declaration: reference.declaration, library: library, sourcePath: reference.sourcePath);

    expect(syntaxOnly.model, isNull);
    expect(syntaxOnly.declaredTypeParameters, orderedEquals(model.declaredTypeParameters.map(same)));
    expect(syntaxOnly.declaredParentTypes, orderedEquals(model.declaredParentTypes.map(same)));
    expect(syntaxOnly.memberLookupParentTypes, orderedEquals(model.memberLookupParentTypes.map(same)));
    expect(syntaxOnly.instanceMemberNames, model.instanceMemberNames);
    expect(syntaxOnly.methods, orderedEquals(model.methods.map(same)));
    expect(syntaxOnly.fields, orderedEquals(model.fields.map(same)));
    expect(syntaxOnly.fieldVariables, orderedEquals(model.fieldVariables.map(same)));
    expect(syntaxOnly.constructors, orderedEquals(model.constructors.map(same)));
  });
}

void _expectCanonicalMemberMetadata(ReferenceTypeDeclaration reference, HeimdallDeclaration model) {
  expect(reference.memberLookupParentTypes, same(model.memberLookupParentTypes));
  expect(reference.instanceMemberNames, same(model.instanceMemberNames));
  expect(reference.methods, same(model.methods));
  expect(reference.fields, same(model.fields));
  expect(reference.fieldVariables, same(model.fieldVariables));
  expect(reference.constructors, same(model.constructors));
}
