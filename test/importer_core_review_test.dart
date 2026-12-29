import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

import 'code_fixtures/reference_private_types/typed_iterable.dart' as native;

const _root = 'test/importer_fixtures/core_review';

Type _typeOf<T>(T value) => T;

void main() {
  test('resolves encoded relative, package, export and part URIs', () {
    final project = const HeimdallFileImporter(useCache: false).importPath('$_root/lib');
    final target = project.fileByRelativePath('target space.dart')!;
    final consumer = project.fileByRelativePath('consumer.dart')!;
    expect(project.resolveDirective(consumer.importDirectives.single).targetFile, same(target));
    expect(project.resolveDirective(consumer.exportDirectives.single).targetFile, same(target));
    expect(project.resolveDirective(project.fileByRelativePath('package_consumer.dart')!.importDirectives.single).targetFile, same(target));
    expect(project.resolveDirective(project.partDirectives.single).targetFile, same(project.fileByRelativePath('part space.dart')));
    expect(project.unresolvedLocalImports, isEmpty);
    Heimdall.classes().that().haveTypeName('Consumer').should().extend('Target').check(project).assertNoFindings();
  });

  test('nested packages retain their own resolution, filters and language version', () {
    final project = const HeimdallFileImporter(useCache: false, importOptions: [IncludeLibraryImportOption()]).importPath(_root);
    for (final name in ['one', 'two']) {
      final consumer = project.fileByRelativePath('packages/$name/lib/consumer.dart')!;
      final target = project.fileByRelativePath('packages/$name/lib/target.dart')!;
      expect(project.packageOf(consumer).name, 'review_nested');
      expect(project.resolveDirective(consumer.importDirectives.single).targetFile, same(target));
      expect(project.internalPackageImports, contains(consumer.importDirectives.single));
      expect(project.externalPackageImports, isNot(contains(consumer.importDirectives.single)));
      expect(Heimdall.code().preferRelativeImports(pathPattern: consumer.relativePath).check(project).findings, hasLength(1));
      expect(Heimdall.code().preferRelativeUris(pathPattern: consumer.relativePath).check(project).findings, hasLength(1));
    }
    expect(project.fileByRelativePath('packages/one/lib/record.dart')!.parseErrors, isEmpty);
    expect(project.fileByRelativePath('packages/two/lib/record.dart')!.parseErrors, isNotEmpty);
    expect(project.files.any((file) => file.relativePath.startsWith('references/')), isFalse);
  });

  test('directory exclusions prune traversal without invoking file predicates on directories', () {
    final visited = <String>[];
    final names = ['ignored'];
    final exclusions = ExcludeDirectoriesImportOption(names);
    names.add('lib');
    final project = HeimdallFileImporter(
      useCache: false,
      importOptions: [
        exclusions,
        PathPredicateImportOption((path) {
          visited.add(path);
          return true;
        }),
      ],
    ).importPath(_root);
    expect(project.fileByRelativePath('ignored/skip.dart'), isNull);
    expect(visited, everyElement(endsWith('.dart')));
    expect(visited.any((path) => PathMatcher.normalizePath(path).contains('/ignored/')), isFalse);
    expect(project.fileByRelativePath('lib/consumer.dart'), isNotNull);
    expect(exclusions.names, ['ignored']);
    expect(exclusions.names.clear, throwsUnsupportedError);
    expect(() => ExcludeDirectoriesImportOption(['../lib']), throwsArgumentError);
  });

  test('reference lookup retains private local types and inherited typed signatures', () {
    final project = HeimdallFileImporter(
      useCache: false,
      referenceOptions: ReferenceImportOptions(packages: ['collection']),
    ).importPath('test/code_fixtures/reference_private_types');
    final library = project.referenceLibraries.library('package:collection/src/wrappers.dart')!;
    final private = project.referenceTypes.inLibrary(library, '_DelegatingIterableBase');
    expect(private.single.declaration, same(library.typeNamed('_DelegatingIterableBase')));
    expect(private.clear, throwsUnsupportedError);
    expect(_typeOf(native.TypedIterable().elementAt(0)), int);
    expect(_typeOf(native.TypedIterable().length), int);
    Heimdall.code().publicSignaturesShouldNotUseDynamic().check(project).assertNoFindings();
  });

  test('shared export paths preserve combinators, cycles, identity and query order', () {
    for (final order in [
      ['base.dart', 'root.dart'],
      ['root.dart', 'base.dart'],
    ]) {
      final project = const HeimdallFileImporter(useCache: false).importPath('$_root/namespaces');
      for (final name in order) {
        final file = project.fileByRelativePath(name)!;
        final types = project.exportedTypeDeclarationsOf(file);
        expect(project.exportedTypeDeclarationsOf(file), orderedEquals(types));
        expect(types.map((type) => type.name), unorderedEquals(name == 'base.dart' ? ['Shared', 'Hidden'] : ['Shared', 'CycleA', 'CycleB']));
        expect(types.clear, throwsUnsupportedError);
      }
      final root = project.fileByRelativePath('root.dart')!;
      final base = project.fileByRelativePath('base.dart')!;
      expect(project.exportedTypeDeclarationsOf(root).first, same(base.declarations.first));
      for (final name in ['cycle_a.dart', 'cycle_b.dart']) {
        expect(project.exportedTypeDeclarationsOf(project.fileByRelativePath(name)!).map((type) => type.name), unorderedEquals(['CycleA', 'CycleB']));
      }
    }
  });
}
