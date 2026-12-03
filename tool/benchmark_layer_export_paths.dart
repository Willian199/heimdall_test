// Run with: dart run tool/benchmark_layer_export_paths.dart [fixture-root]
// Imports once; measured checks exclude parsing and filesystem access.
import 'dart:convert';
import 'dart:io';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/library/layers/layer_export_path.dart';

void main(List<String> arguments) {
  final project = const HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions.none()).importPath(
    arguments.isEmpty ? 'test/architecture_fixtures/layer_dependency_paths/barrel_exports/cases/shared_diamond/lib' : arguments.single,
  );
  final source = project.fileByRelativePath('services/consumer.dart')!;
  final barrel = project.fileByRelativePath('api/entry.dart')!;
  final paths = LayerExportPathIndex(project).throughImport(barrel, source.importDirectives.single, '../api/entry.dart').length;
  final measurements = <String, Object>{};
  var checksum = 0;
  for (final fallback in [true, false]) {
    final builder = Heimdall.layers().layer('Services').definedBy(['services/**']);
    if (fallback) {
      builder.layer('Wire').definedByDependencyPaths(['wire/**']);
    }
    final rule = builder.whereLayer('Services').mayNotAccessAnyLayer().consideringOnlyDependenciesInLayers().asRule();
    for (var i = 0; i < 3; i++) {
      checksum += rule.check(project).findings.length;
    }
    final samples = <int>[];
    for (var i = 0; i < 7; i++) {
      final timer = Stopwatch()..start();
      final report = rule.check(project);
      timer.stop();
      if (report.findings.length != (fallback ? 1 : 0)) {
        throw StateError('Unexpected dependency findings.');
      }
      checksum += report.findings.length;
      samples.add(timer.elapsedMicroseconds);
    }
    samples.sort();
    measurements[fallback ? 'with_fallback' : 'without_fallback'] = {
      'median_ms': samples[3] / 1000,
      'min_ms': samples.first / 1000,
      'max_ms': samples.last / 1000,
    };
  }
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      'files': project.files.length,
      'representative_paths': paths,
      'samples': 7,
      'checksum': checksum,
      'measurements': measurements,
    }),
  );
}
