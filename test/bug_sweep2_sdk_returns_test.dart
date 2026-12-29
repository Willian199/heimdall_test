import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  const importer = HeimdallFileImporter(useCache: false);
  final project = importer.importPath('test/bug_sweep2_fixtures');
  setUpAll(() => expect(project.parseErrors, isEmpty, reason: project.parseErrors.join('\n')));

  for (final (file, count) in [('shadowed_sdk.dart', 4), ('prefixed_shadowed_sdk.dart', 2)]) {
    test('$file does not apply SDK inference to project declarations', () {
      final report = Heimdall.code().publicSignaturesShouldNotUseDynamic(pathPattern: 'lib/$file').check(project);
      expect(report.checkedCount, count);
      expect(report.findings, isEmpty);
    });
  }

  test('SDK callbacks and explicit arguments can produce concrete returns from dynamic receivers', () {
    final report = Heimdall.code().publicSignaturesShouldNotUseDynamic(pathPattern: 'lib/sdk_concrete_returns.dart').check(project);
    expect(report.checkedCount, 41);
    expect(
      report.findings.map((finding) => finding.message),
      unorderedEquals([
        for (final name in ['rawListFromConcrete', 'rawListUnmodifiableConcrete', 'rawMapFromConcrete', 'rawMapUnmodifiableConcrete'])
          '$name has public dynamic type',
      ]),
    );
  });

  final generic = Heimdall.code().publicSignaturesShouldNotUseDynamic(pathPattern: 'lib/sdk_generic_returns.dart').check(project);
  final messages = generic.findings.map((finding) => finding.message).toList();

  const names = [
    'streamMap',
    'streamAsyncMap',
    'streamAsyncExpand',
    'streamExpand',
    'streamWhere',
    'streamTake',
    'streamTakeWhile',
    'streamSkip',
    'streamSkipWhile',
    'streamDistinct',
    'streamHandleError',
    'streamTimeout',
    'streamBroadcast',
    'streamCast',
    'futureAsStream',
    'streamFirst',
    'streamLast',
    'streamSingle',
    'streamElementAt',
    'streamFirstWhere',
    'streamLastWhere',
    'streamSingleWhere',
    'streamToList',
    'streamToSet',
    'streamReduce',
    'streamFold',
    'streamListen',
    'streamDrain',
    'streamPipe',
    'streamMapFirst',
    'futureThenDynamic',
    'futureThenInferred',
    'futureThenValue',
    'futureThenMappedIndex',
    'futureThenMapLookup',
    'futureCatchError',
    'futureWhenComplete',
    'futureWhenCompleteDynamic',
    'futureTimeout',
    'futureTimeoutFallback',
    'futureAsStreamDirect',
    'futureSync',
    'futureMicrotask',
    'futureDelayed',
    'futureAny',
    'futureWait',
    'futureError',
    'futureSyncIndex',
    'futureDelayedLookup',
    'futureWaitEager',
    'futureThenThen',
    'futureThenAsStreamFirst',
    'futureThenCatchError',
    'futureThenTimeout',
    'futureThenWhenComplete',
    'whereTypeInferred',
    'whereTypeDynamic',
    'reduceDynamic',
    'foldDynamic',
    'iterableIndexed',
    'listAsMapValue',
    'listFrom',
    'listOf',
    'listUnmodifiable',
    'listGenerate',
    'listFilled',
    'listEmpty',
    'setFrom',
    'setOf',
    'setUnmodifiable',
    'setIdentity',
    'setLookup',
    'setUnion',
    'setIntersection',
    'setDifference',
    'iterableGenerate',
    'iterableEmpty',
    'listFromIterable',
    'setFromIterable',
    'listGenerateConditional',
    'mapMap',
    'mapMapExplicit',
    'mapMapKeyDynamic',
    'mapMapValueDynamic',
    'mapFrom',
    'mapOf',
    'mapUnmodifiable',
    'mapIdentity',
    'mapFromEntries',
    'mapFromIterable',
    'mapFromIterables',
    'mapStringKeyDynamicValue',
    'mapDynamicKeyIntValue',
    'dynamicMapEntry',
    'dynamicMapEntryKey',
    'dynamicMapEntryValue',
    'mappedEntriesDynamicKey',
    'mappedValuesDynamic',
    'mapMapCascade',
    'mapUnmodifiableFromEntries',
  ];

  test('every generic return is checked exactly once', () {
    expect(names.toSet(), hasLength(100));
    expect(generic.checkedCount, names.length);
    expect(messages, hasLength(names.length));
  });

  for (final name in names) {
    test('$name exposes dynamic through an SDK generic return', () {
      expect(messages.where((message) => message == '$name has public dynamic type'), hasLength(1));
    });
  }
}
