import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  const fixture = 'test/code_fixtures/external_registry';
  final options = ReferenceImportOptions(sdkLibraries: [], packages: ['a', 'b', 'c']);

  HeimdallProject load({ReferenceImportOptions? configuration, String application = 'app'}) =>
      HeimdallFileImporter(useCache: false, referenceOptions: configuration ?? options).importPath('$fixture/$application/lib');

  test('importPath fixes exact inputs and parts before the first query', () {
    const uri = 'package:c/c.dart';
    final project = load(
      configuration: ReferenceImportOptions(sdkLibraries: [], packageLibraries: [uri]),
    );
    final registry = project.referenceSources;
    expect(registry.packages.keys, ['c']);
    expect(registry.packages['c']!.files, isEmpty);
    final declared = registry.inputsFor(uri);
    expect(declared.map((input) => input.path.replaceAll(r'\', '/').split('/').last), ['c.dart', 'part.dart']);
    expect(declared.clear, throwsUnsupportedError);
    expect(registry.inputsFor('package:c/part.dart'), isEmpty);
    expect(registry.inputsFor('package:c/other.dart'), isEmpty);
    expect(() => registry.declareInputs({}, {}), throwsStateError);
    expect(project.referenceLibraries.sourceFiles(uri).map((source) => source.absolutePath), declared.map((input) => input.path));
  });

  test('whole-package queries cannot add undeclared paths or read a part as a library', () {
    final project = load();
    final registry = project.referenceSources;
    expect(registry.inputsFor('package:c/other.dart'), hasLength(1));
    for (final uri in ['package:c/missing.dart', 'package:c/part.dart']) {
      expect(project.referenceOptions.allows(uri), isTrue);
      expect(registry.inputsFor(uri), isEmpty);
      expect(project.referenceLibraries.sourceFiles(uri), isEmpty);
    }
    expect(project.referenceLibraries.sourceFiles('package:c/c.dart'), hasLength(2));
  });

  test('disabled references seal an empty registry', () {
    final project = load(configuration: const ReferenceImportOptions.none());
    expect(project.externalPackages, isEmpty);
    expect(project.referenceSources.inputsFor('dart:core'), isEmpty);
    expect(() => project.referenceSources.declareInputs({}, {}), throwsStateError);
  });

  test('dependency metadata is registered once before sources are materialized', () {
    final project = load();
    expect(project.externalPackages.keys, containsAll(['a', 'b', 'c']));
    expect(project.externalPackages['c']!.files, isEmpty);
    expect(() => project.externalPackages.clear(), throwsUnsupportedError);
    expect(project.referenceLibraries.library('package:c/c.dart'), same(project.referenceLibraries.library('package:c/c.dart')));
    expect(project.externalPackages['c']!.files, isEmpty);
  });

  test('configured SDK libraries have package metadata before any AST is loaded', () {
    final project = load(configuration: const ReferenceImportOptions.defaults());
    expect(project.externalPackages.keys, containsAll(project.referenceOptions.sdkLibraries));
    for (final uri in project.referenceOptions.sdkLibraries) {
      final package = project.externalPackages[uri]!;
      expect(package.origin, HeimdallPackageOrigin.dartSdk);
      expect(package.files, isEmpty);
      expect(project.referenceLibraries.library(uri), same(project.referenceLibraries.library(uri)));
      expect(package.files, isEmpty);
    }
  });

  test('A and B share every canonical C source, declaration and member', () {
    final project = load();
    final origin = project.classDeclarations.single.node;
    final package = project.externalPackages['c']!;
    final files = package.files;
    final first = project.referenceTypes.visible(origin, 'Shared', prefix: 'a').single;
    final library = first.library!;
    final source = library.sourceFiles.first;
    final declaration = first.model!;
    final member = declaration.members.firstWhere((member) => member.name == 'marker');
    expect(files, hasLength(2));
    expect(source.package, same(package));
    expect(source.members, contains(same(declaration)));
    expect(member.owner, same(declaration));
    expect(project.packageOf(source), same(package));
    expect(project.declarationOf(declaration.node), same(declaration));
    expect(project.memberOf(member.node), same(member));
    expect(source.partUnits.single.libraryUnits, same(source.libraryUnits));
    expect(library.sourceFiles.last.libraryTypesNamed('_Private'), hasLength(1));
    final sources = library.sourceFiles;
    final second = project.referenceTypes.visible(origin, 'Shared', prefix: 'b').single;
    expect(second.library, same(library));
    expect(second.model, same(declaration));
    expect(second.model!.members, contains(same(member)));
    expect(second.library!.sourceFiles, same(sources));
    expect(second.library!.sourceFiles, orderedEquals(sources));
    final b = project.referenceLibraries.library('package:b/b.dart')!;
    expect(project.referenceTypes.inLibrary(b, 'Shared').single.model, same(declaration));
    Heimdall.classes()
        .that()
        .haveTypeName('Subject')
        .should()
        .extend('a.Shared', resolution: TypeResolution.hierarchy)
        .check(project)
        .assertNoFindings();
    expect(library.sourceFiles, same(library.sourceFiles));
    expect(package.files, same(files));
    expect(package.files, hasLength(2));
    expect(package.libraries[Uri.parse('package:c/c.dart')], same(library));
    expect(project.files, hasLength(1));
    expect(project.members, isEmpty);
    expect(() => package.files.clear(), throwsUnsupportedError);
    expect(() => package.libraries.clear(), throwsUnsupportedError);
    expect(project.referenceTypes.visible(origin, '_Private', prefix: 'a'), isEmpty);
  });

  test('cycles terminate and different libraries retain one package identity', () {
    final project = load();
    final origin = project.classDeclarations.single.node;
    expect(project.referenceTypes.visible(origin, 'Missing', prefix: 'a'), isEmpty);
    final first = project.referenceLibraries.library('package:c/c.dart')!;
    final second = project.referenceLibraries.library('package:c/other.dart')!;
    expect(first.package, same(second.package));
    expect(first.package!.files, hasLength(3));
    expect(first.package!.libraries, hasLength(2));
  });

  test('repeated part directives do not duplicate source or member models', () {
    final project = load();
    final library = project.referenceLibraries.library('package:c/repeated_parts.dart')!;
    expect(library.sourceFiles, hasLength(2));
    expect(library.package!.files, hasLength(2));
    expect(library.sourceFiles.first.partUnits, hasLength(1));
    final part = library.sourceFiles.last;
    expect(part.libraryUnits.where((source) => identical(source, part)), hasLength(1));
    expect(project.declarationOf(part.members.single.node), same(part.members.single));
  });

  test('independent snapshots preserve their own package content and AST identities', () {
    final first = load();
    final library = first.referenceLibraries.library('package:c/c.dart')!;
    final source = library.sourceFiles.first;
    final unchanged = load().referenceLibraries.library('package:c/c.dart')!;
    expect(unchanged.sourceFiles.first, isNot(same(source)));
    expect(unchanged.types, contains('Shared'));
    final second = load(application: 'changed/app');
    final other = second.referenceLibraries.library('package:c/c.dart')!;
    expect(library.types, contains('Shared'));
    expect(other.types, contains('Changed'));
    expect(other.sourceFiles.first, isNot(same(source)));
    expect(other.package, isNot(same(library.package)));
    expect(() => second.declarationOf(source.members.first.node), throwsStateError);
    HeimdallFileImporter.clearCache();
    expect(library.sourceFiles.first, same(source));
  });

  test('loading a package does not grant access to sibling libraries', () {
    final project = load(
      configuration: ReferenceImportOptions(sdkLibraries: [], packageLibraries: ['package:c/c.dart']),
    );
    expect(project.referenceLibraries.library('package:c/c.dart')!.types, contains('Shared'));
    expect(project.referenceLibraries.library('package:c/other.dart'), isNull);
    expect(project.referenceLibraries.sourceFiles('package:c/other.dart'), isEmpty);
    expect(project.externalPackages['c']!.files, hasLength(2));
    expect(project.referenceLibraries.library('package:a/a.dart'), isNull);
  });
}
