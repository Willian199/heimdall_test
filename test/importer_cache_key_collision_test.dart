import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  test('uncached imports do not read cache keys or share snapshots', () {
    const importer = HeimdallFileImporter(useCache: false, importOptions: [_UncachedFixtureOption()]);
    const root = 'test/importer_fixtures/cache_key_collision';

    final first = importer.importPath(root);
    final second = importer.importPath(root);

    expect(first.files.map((file) => file.relativePath), ['lib/first.dart']);
    expect(second.files.map((file) => file.relativePath), ['lib/first.dart']);
    expect(second, isNot(same(first)));
  });

  test('different import option lists do not share a cache entry', () {
    HeimdallFileImporter.clearCache();
    const root = 'test/importer_fixtures/cache_key_collision';

    final firstOptionsProject = HeimdallFileImporter(
      importOptions: [
        _FixtureOption('first|second', (path) => path.endsWith('first.dart')),
      ],
    ).importPath(root);
    final secondOptionsProject = HeimdallFileImporter(
      importOptions: [
        _FixtureOption('first', (_) => true),
        _FixtureOption('second', (path) => path.endsWith('second.dart')),
      ],
    ).importPath(root);

    expect(
      firstOptionsProject.files.map((file) => file.relativePath),
      ['lib/first.dart'],
    );
    expect(
      secondOptionsProject.files.map((file) => file.relativePath),
      ['lib/second.dart'],
    );
  });
}

final class _UncachedFixtureOption implements ImportOption {
  const _UncachedFixtureOption();

  @override
  String get cacheKey => throw StateError('An uncached import must not evaluate cache keys.');

  @override
  bool includes(String absolutePath) => absolutePath.endsWith('first.dart');
}

final class _FixtureOption implements ImportOption {
  const _FixtureOption(this.cacheKey, this.predicate);

  @override
  final String cacheKey;

  final bool Function(String absolutePath) predicate;

  @override
  bool includes(String absolutePath) => predicate(absolutePath);
}
