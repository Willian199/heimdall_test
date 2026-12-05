import 'dart:async';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

const _root = 'test/importer_fixtures/reference_readers/consumer/lib';
const _definitions = 'package:review_reference/definitions.dart';
const _second = 'package:review_reference/second.dart';

Future<List<String>> _captureReads(void Function() read) async {
  final messages = <String>[];
  final finished = Completer<void>();
  runZoned(
    read,
    zoneSpecification: ZoneSpecification(
      print: (self, parent, zone, message) {
        messages.add(message);
        if (message.startsWith('[Heimdall][reference-import]') && !finished.isCompleted) {
          finished.complete();
        }
      },
    ),
  );
  await finished.future.timeout(const Duration(seconds: 15));
  await Future<void>.delayed(Duration.zero);
  return messages;
}

void main() {
  tearDown(HeimdallFileImporter.clearCache);

  test('one preparation reads disconnected package libraries and logs their complete reading time', () async {
    final project = HeimdallFileImporter(
      useCache: false,
      referenceOptions: ReferenceImportOptions(sdkLibraries: [], packages: ['review_reference']),
    ).importPath(_root);
    final messages = await _captureReads(() {
      final reader = project.referenceLibraries;
      expect(reader.library(_definitions)!.types, contains('PrimaryOnly'));
      expect(reader.library(_second)!.types, contains('PrimarySecond'));
      expect(reader.library('package:review_reference/not_available.dart')!.units, isEmpty);
      expect(reader.library(_definitions)!.types, contains('PrimaryOnly'));
    });
    expect(messages.where((message) => message.contains('uri=$_definitions ')), hasLength(1));
    expect(messages.where((message) => message.contains('uri=$_second ')), hasLength(1));
    final library = messages.singleWhere((message) => message.contains('uri=$_second '));
    expect(library, contains('status=loaded units=1'));
    expect(library, matches(RegExp(r'read=\d+\.\d{3}ms preparationElapsed=\d+\.\d{3}ms')));
    final summary = messages.where((message) => message.startsWith('[Heimdall][reference-import]'));
    expect(summary, hasLength(1));
    expect(summary.single, contains('status=completed'));
    for (final phase in ['context', 'discovery', 'read', 'ready', 'shutdown', 'total']) {
      expect(summary.single, matches(RegExp('$phase=\\d+\\.\\d{3}ms')));
    }
  });

  test('one preparation reads disconnected exact library entries without permitting other sources', () async {
    final project = HeimdallFileImporter(
      useCache: false,
      referenceOptions: ReferenceImportOptions(sdkLibraries: [], packageLibraries: [_definitions, _second]),
    ).importPath(_root);
    final messages = await _captureReads(() {
      expect(project.referenceLibraries.library(_definitions)!.types, contains('PrimaryOnly'));
      expect(project.referenceLibraries.library(_second)!.types, contains('PrimarySecond'));
      expect(project.referenceLibraries.library('package:review_reference/graph_root.dart'), isNull);
    });
    final summaries = messages.where((message) => message.startsWith('[Heimdall][reference-import]'));
    expect(summaries, hasLength(1));
    expect(summaries.single, contains('status=completed libraries=2'));
    expect(messages.where((message) => message.startsWith('[Heimdall][reference-library]')), hasLength(2));
  });

  test('failed preparation logs its elapsed time and preserves the original exception', () async {
    final project = HeimdallFileImporter(
      useCache: false,
      referenceOptions: ReferenceImportOptions(sdkPath: 'test/importer_fixtures/reference_readers/missing_sdk'),
    ).importPath(_root);
    final messages = await _captureReads(() {
      expect(() => project.referenceLibraries.library('dart:core')!.units, throwsArgumentError);
    });
    expect(messages, hasLength(1));
    expect(messages.single, contains('status=failed libraries=0'));
    expect(messages.single, matches(RegExp(r'total=\d+\.\d{3}ms')));
  });
}
