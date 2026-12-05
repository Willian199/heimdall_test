import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

import 'support/memory_freeze_store.dart';

void main() {
  const importer = HeimdallFileImporter(useCache: false);
  const fixture = 'test/importer_fixtures/review_project';

  for (final layout in ['features', 'src/features']) {
    test('default feature rules work across import roots for $layout', () {
      final fixtureRoot = '$fixture/feature_${layout.startsWith('src') ? 'src' : 'plain'}';
      for (final root in ['', '/lib', '/lib/$layout']) {
        final project = importer.importPath('$fixtureRoot$root');
        expect(Heimdall.dependencies().featuresShouldNotDependOnEachOther().check(project).findings, hasLength(1));
        expect(Heimdall.dependencies().featuresShouldNotDependOnEachOther(sharedSlices: ['b']).check(project).findings, isEmpty);
      }
      final project = importer.importPath('$fixtureRoot/lib');
      expect(Heimdall.dependencies().featuresShouldNotDependOnEachOther(featurePattern: '$layout/(*)').check(project).findings, hasLength(1));
    });
  }

  test('cyclic exports remain complete in either query order and respect combinators', () {
    for (final order in [
      ['a.dart', 'b.dart'],
      ['b.dart', 'a.dart'],
    ]) {
      final project = importer.importPath('$fixture/lib/cycles');
      for (final name in order) {
        final file = project.fileByRelativePath(name)!;
        expect(project.exportedTypeDeclarationsOf(file).map((type) => type.name), unorderedEquals(['A', 'B']));
      }
      final barrel = project.fileByRelativePath('barrel.dart')!;
      expect(project.exportedTypeDeclarationsOf(barrel).map((type) => type.name), unorderedEquals(['A', 'B']));
    }
  });

  test('freeze survives relocation and reports changed import roots and new findings', () {
    final store = MemoryFreezeStore();
    final rule = Heimdall.classes().should().beFinal().freeze(store: store);
    final original = importer.importPath('$fixture/freeze/original/lib');
    expect(rule.check(original).findings, hasLength(1));
    expect(rule.check(importer.importPath('$fixture/freeze/copy/lib')).findings, isEmpty);
    expect(rule.check(importer.importPath('$fixture/freeze/copy')).findings, hasLength(1));
    final changed = importer.importPath('$fixture/freeze/changed/lib');
    expect(rule.check(changed).findings, hasLength(1));
    expect(rule.check(changed).findings, hasLength(1));
    expect(rule.check(importer.importPath('$fixture/freeze/resolved/lib')).findings, hasLength(1));
    // A resolved baseline entry must be reported again if it reappears.
    expect(rule.check(original).findings, hasLength(1));
  });
}
