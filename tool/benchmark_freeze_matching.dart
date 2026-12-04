// Run with: dart run tool/benchmark_freeze_matching.dart
// Imports once; samples exclude source discovery and parsing.
import 'dart:convert';
import 'dart:io';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/core/freeze/finding_paths.dart';
import 'package:heimdall_test/src/core/freeze/freeze_identity.dart';
import 'package:heimdall_test/src/core/freeze/freeze_matching.dart';
import 'package:heimdall_test/src/core/freeze/freeze_store.dart';

void main() {
  const matcher = FreezeMatcher();
  final measurements = <String, Object>{};
  var checksum = 0;

  void measure(String name, int Function() operation) {
    for (var index = 0; index < 2; index++) {
      checksum += operation();
    }
    final samples = <int>[];
    for (var index = 0; index < 3; index++) {
      final stopwatch = Stopwatch()..start();
      checksum += operation();
      stopwatch.stop();
      samples.add(stopwatch.elapsedMicroseconds);
    }
    samples.sort();
    measurements[name] = {'median_us': samples[1], 'min_us': samples.first, 'max_us': samples.last};
  }

  final leaf = ['ignoreLocation', 'lib', 'case.dart', 'cause', null, <Object>[]];
  final atomic = FreezeEntry(jsonEncode(leaf), 'case.dart');
  final group = FreezeEntry(
    jsonEncode([
      'ignoreLocation',
      'lib',
      'case.dart',
      'group',
      null,
      <Object>[],
      [
        [leaf],
        [leaf],
      ],
    ]),
    'case.dart',
  );
  for (final count in [2000, 4000, 8000, 16000]) {
    for (final entry in [atomic, group]) {
      final current = List.filled(count, entry);
      final known = [entry.withCount(count ~/ 2)];
      measure('${identical(entry, atomic) ? 'atomic' : 'group'}_duplicates_$count', () {
        final result = matcher.match(current, known);
        if (result.accepted.length != count ~/ 2) {
          throw StateError('Incorrect occurrence count.');
        }
        return result.accepted.length;
      });
    }
  }
  final validGroups = [
    for (var index = 0; index < 500; index++)
      FreezeEntry(
        jsonEncode([
          'ignoreLocation',
          'lib',
          'case.dart',
          'group',
          null,
          <Object>[],
          [
            [
              [...leaf.take(3), 'cause $index', null, <Object>[]],
            ],
          ],
        ]),
        'case.dart',
      ),
  ];
  measure('distinct_groups_500', () {
    final result = matcher.match(validGroups, validGroups);
    if (result.accepted.length != validGroups.length) {
      throw StateError('An unchanged group escaped the baseline.');
    }
    return result.accepted.length;
  });

  final project = const HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions.none()).importPath(
    'test/importer_fixtures/freeze/original/lib',
  );
  final file = project.files.single;
  final finding = HeimdallValidationInfo.forSubject(
    file,
    'group',
    alternatives: [
      HeimdallFindingAlternative(
        description: 'causes',
        findings: [
          for (var index = 16000; index > 0; index--) HeimdallValidationInfo(filePath: file.absolutePath, message: 'cause $index'),
        ],
      ),
    ],
  );
  measure('group_identity_16000_causes', () {
    final resolver = FreezeIdentityResolver(
      project,
      paths: FindingPaths(project),
      algorithm: FreezeAlgorithm.ignoreLocation,
      algorithmsByDiagnostic: const {},
      ignoreComments: true,
      ignoreWhitespace: true,
      onMissingIdentity: FreezeIdentityFallback.fail,
      identityProvider: null,
    );
    return resolver.entryFor(finding).key.length;
  });
  stdout.writeln(const JsonEncoder.withIndent('  ').convert({'samples': 3, 'checksum': checksum, 'measurements': measurements}));
}
