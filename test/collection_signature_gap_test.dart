import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

// Compile the same fixture that the importer reads under its own lib/ directory.
// ignore: avoid_relative_lib_imports
import 'collection_signature_gap_fixtures/lib/sdk_collection_gaps.dart' as examples;

// Let Dart infer T from the actual closure, without executing the operation.
Type _returnType<T>(T Function() callback) => T;

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/collection_signature_gap_fixtures');
  final report = Heimdall.code().publicSignaturesShouldNotUseDynamic(pathPattern: 'lib/sdk_collection_gaps.dart').check(project);
  final messages = report.findings.map((finding) => finding.message).toList();
  final returns = <String, Type>{
    'queueLeak01': _returnType(examples.queueLeak01),
    'queueLeak02': _returnType(examples.queueLeak02),
    'queueLeak03': _returnType(examples.queueLeak03),
    'queueLeak04': _returnType(examples.queueLeak04),
    'queueLeak05': _returnType(examples.queueLeak05),
    'queueLeak06': _returnType(examples.queueLeak06),
    'queueLeak07': _returnType(examples.queueLeak07),
    'queueLeak08': _returnType(examples.queueLeak08),
    'queueLeak09': _returnType(examples.queueLeak09),
    'queueLeak10': _returnType(examples.queueLeak10),
    'listQueueLeak01': _returnType(examples.listQueueLeak01),
    'listQueueLeak02': _returnType(examples.listQueueLeak02),
    'listQueueLeak03': _returnType(examples.listQueueLeak03),
    'listQueueLeak04': _returnType(examples.listQueueLeak04),
    'listQueueLeak05': _returnType(examples.listQueueLeak05),
    'listQueueLeak06': _returnType(examples.listQueueLeak06),
    'listQueueLeak07': _returnType(examples.listQueueLeak07),
    'listQueueLeak08': _returnType(examples.listQueueLeak08),
    'listQueueLeak09': _returnType(examples.listQueueLeak09),
    'listQueueLeak10': _returnType(examples.listQueueLeak10),
    'doubleLinkedQueueLeak01': _returnType(examples.doubleLinkedQueueLeak01),
    'doubleLinkedQueueLeak02': _returnType(examples.doubleLinkedQueueLeak02),
    'doubleLinkedQueueLeak03': _returnType(examples.doubleLinkedQueueLeak03),
    'doubleLinkedQueueLeak04': _returnType(examples.doubleLinkedQueueLeak04),
    'doubleLinkedQueueLeak05': _returnType(examples.doubleLinkedQueueLeak05),
    'doubleLinkedQueueLeak06': _returnType(examples.doubleLinkedQueueLeak06),
    'doubleLinkedQueueLeak07': _returnType(examples.doubleLinkedQueueLeak07),
    'doubleLinkedQueueLeak08': _returnType(examples.doubleLinkedQueueLeak08),
    'doubleLinkedQueueLeak09': _returnType(examples.doubleLinkedQueueLeak09),
    'doubleLinkedQueueLeak10': _returnType(examples.doubleLinkedQueueLeak10),
    'hashSetLeak01': _returnType(examples.hashSetLeak01),
    'hashSetLeak02': _returnType(examples.hashSetLeak02),
    'hashSetLeak03': _returnType(examples.hashSetLeak03),
    'hashSetLeak04': _returnType(examples.hashSetLeak04),
    'hashSetLeak05': _returnType(examples.hashSetLeak05),
    'hashSetLeak06': _returnType(examples.hashSetLeak06),
    'hashSetLeak07': _returnType(examples.hashSetLeak07),
    'hashSetLeak08': _returnType(examples.hashSetLeak08),
    'hashSetLeak09': _returnType(examples.hashSetLeak09),
    'hashSetLeak10': _returnType(examples.hashSetLeak10),
    'linkedHashSetLeak01': _returnType(examples.linkedHashSetLeak01),
    'linkedHashSetLeak02': _returnType(examples.linkedHashSetLeak02),
    'linkedHashSetLeak03': _returnType(examples.linkedHashSetLeak03),
    'linkedHashSetLeak04': _returnType(examples.linkedHashSetLeak04),
    'linkedHashSetLeak05': _returnType(examples.linkedHashSetLeak05),
    'linkedHashSetLeak06': _returnType(examples.linkedHashSetLeak06),
    'linkedHashSetLeak07': _returnType(examples.linkedHashSetLeak07),
    'linkedHashSetLeak08': _returnType(examples.linkedHashSetLeak08),
    'linkedHashSetLeak09': _returnType(examples.linkedHashSetLeak09),
    'linkedHashSetLeak10': _returnType(examples.linkedHashSetLeak10),
    'splayTreeSetLeak01': _returnType(examples.splayTreeSetLeak01),
    'splayTreeSetLeak02': _returnType(examples.splayTreeSetLeak02),
    'splayTreeSetLeak03': _returnType(examples.splayTreeSetLeak03),
    'splayTreeSetLeak04': _returnType(examples.splayTreeSetLeak04),
    'splayTreeSetLeak05': _returnType(examples.splayTreeSetLeak05),
    'splayTreeSetLeak06': _returnType(examples.splayTreeSetLeak06),
    'splayTreeSetLeak07': _returnType(examples.splayTreeSetLeak07),
    'splayTreeSetLeak08': _returnType(examples.splayTreeSetLeak08),
    'splayTreeSetLeak09': _returnType(examples.splayTreeSetLeak09),
    'splayTreeSetLeak10': _returnType(examples.splayTreeSetLeak10),
    'hashMapLeak01': _returnType(examples.hashMapLeak01),
    'hashMapLeak02': _returnType(examples.hashMapLeak02),
    'hashMapLeak03': _returnType(examples.hashMapLeak03),
    'hashMapLeak04': _returnType(examples.hashMapLeak04),
    'hashMapLeak05': _returnType(examples.hashMapLeak05),
    'hashMapLeak06': _returnType(examples.hashMapLeak06),
    'hashMapLeak07': _returnType(examples.hashMapLeak07),
    'hashMapLeak08': _returnType(examples.hashMapLeak08),
    'hashMapLeak09': _returnType(examples.hashMapLeak09),
    'hashMapLeak10': _returnType(examples.hashMapLeak10),
    'linkedHashMapLeak01': _returnType(examples.linkedHashMapLeak01),
    'linkedHashMapLeak02': _returnType(examples.linkedHashMapLeak02),
    'linkedHashMapLeak03': _returnType(examples.linkedHashMapLeak03),
    'linkedHashMapLeak04': _returnType(examples.linkedHashMapLeak04),
    'linkedHashMapLeak05': _returnType(examples.linkedHashMapLeak05),
    'linkedHashMapLeak06': _returnType(examples.linkedHashMapLeak06),
    'linkedHashMapLeak07': _returnType(examples.linkedHashMapLeak07),
    'linkedHashMapLeak08': _returnType(examples.linkedHashMapLeak08),
    'linkedHashMapLeak09': _returnType(examples.linkedHashMapLeak09),
    'linkedHashMapLeak10': _returnType(examples.linkedHashMapLeak10),
    'splayTreeMapLeak01': _returnType(examples.splayTreeMapLeak01),
    'splayTreeMapLeak02': _returnType(examples.splayTreeMapLeak02),
    'splayTreeMapLeak03': _returnType(examples.splayTreeMapLeak03),
    'splayTreeMapLeak04': _returnType(examples.splayTreeMapLeak04),
    'splayTreeMapLeak05': _returnType(examples.splayTreeMapLeak05),
    'splayTreeMapLeak06': _returnType(examples.splayTreeMapLeak06),
    'splayTreeMapLeak07': _returnType(examples.splayTreeMapLeak07),
    'splayTreeMapLeak08': _returnType(examples.splayTreeMapLeak08),
    'splayTreeMapLeak09': _returnType(examples.splayTreeMapLeak09),
    'splayTreeMapLeak10': _returnType(examples.splayTreeMapLeak10),
    'unmodifiableMapViewLeak01': _returnType(examples.unmodifiableMapViewLeak01),
    'unmodifiableMapViewLeak02': _returnType(examples.unmodifiableMapViewLeak02),
    'unmodifiableMapViewLeak03': _returnType(examples.unmodifiableMapViewLeak03),
    'unmodifiableMapViewLeak04': _returnType(examples.unmodifiableMapViewLeak04),
    'unmodifiableMapViewLeak05': _returnType(examples.unmodifiableMapViewLeak05),
    'unmodifiableMapViewLeak06': _returnType(examples.unmodifiableMapViewLeak06),
    'unmodifiableMapViewLeak07': _returnType(examples.unmodifiableMapViewLeak07),
    'unmodifiableMapViewLeak08': _returnType(examples.unmodifiableMapViewLeak08),
    'unmodifiableMapViewLeak09': _returnType(examples.unmodifiableMapViewLeak09),
    'unmodifiableMapViewLeak10': _returnType(examples.unmodifiableMapViewLeak10),
  };

  setUpAll(() {
    expect(project.parseErrors, isEmpty);
    expect(returns, hasLength(100));
    expect(report.checkedCount, returns.length);
    expect(project.declarations.where((item) => item.isPublic).map((item) => item.name), unorderedEquals(returns.keys));
  });

  test('Dart infers a dynamic return for every collection operation', () {
    for (final entry in returns.entries) {
      expect(entry.value, dynamic, reason: entry.key);
    }
  });

  test('every finding belongs to a fixture and is reported only once', () {
    expect(messages, everyElement(isIn(returns.keys.map((name) => '$name has public dynamic type'))));
    expect(messages.toSet(), hasLength(messages.length));
  });

  for (final name in returns.keys) {
    test('$name exposes dynamic through dart:collection', () {
      expect(messages, contains('$name has public dynamic type'));
    });
  }
}
