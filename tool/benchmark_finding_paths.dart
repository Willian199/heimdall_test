// Run with: dart run tool/benchmark_finding_paths.dart [source-directory]
// Imports once; measured samples exclude parsing and filesystem access.
import 'dart:convert';
import 'dart:io';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/core/freeze/finding_paths.dart';

void main(List<String> arguments) {
  final project = const HeimdallFileImporter(
    useCache: false,
    referenceOptions: ReferenceImportOptions.none(),
  ).importPath(arguments.isEmpty ? 'lib' : arguments.single);
  if (project.files.isEmpty) {
    throw StateError('The benchmark needs source files.');
  }
  final first = project.files.first;
  final variants = [first.relativePath, './${first.relativePath}', Uri.file(first.absolutePath).toString()];
  const ruleCount = 30;
  const findingCount = 20000;
  final store = _MemoryStore();
  final rule = Heimdall.files().should().satisfy(HeimdallCondition('benchmark', (file, _) => HeimdallFindings(subject: file, passed: false)));
  rule.freeze(store: store, algorithm: FreezeAlgorithm.ignoreLocation).check(project);
  final frozen = rule.freeze(store: store, algorithm: FreezeAlgorithm.ignoreLocation, updateMode: FreezeUpdateMode.readOnly);
  final measurements = <String, Object?>{};
  var checksum = 0;

  void measure(String name, int Function() operation) {
    for (var i = 0; i < 2; i++) {
      checksum += operation();
    }
    final samples = <int>[];
    for (var i = 0; i < 5; i++) {
      final timer = Stopwatch()..start();
      checksum += operation();
      timer.stop();
      samples.add(timer.elapsedMicroseconds);
    }
    samples.sort();
    measurements[name] = {'median_ms': samples[2] / 1000, 'min_ms': samples.first / 1000, 'max_ms': samples.last / 1000};
  }

  measure('many_rules_native_paths', () {
    var result = 0;
    for (var i = 0; i < ruleCount; i++) {
      final paths = FindingPaths(project);
      for (final file in project.files) {
        final resolved = paths.resolve(file.absolutePath, findSource: true);
        result += resolved.path.length + (identical(resolved.file, file) ? 1 : 0);
      }
    }
    return result;
  });
  measure('repeated_findings_one_file', () {
    final paths = FindingPaths(project);
    var result = 0;
    for (var i = 0; i < findingCount; i++) {
      result += paths.resolve(first.absolutePath, findSource: true).path.length;
    }
    return result;
  });
  measure('repeated_path_aliases', () {
    final paths = FindingPaths(project);
    var result = 0;
    for (var i = 0; i < findingCount; i++) {
      result += paths.resolve(variants[i % variants.length], findSource: i.isEven).path.length;
    }
    return result;
  });
  measure('cold_resolver_single_finding', () {
    var result = 0;
    for (var i = 0; i < ruleCount; i++) {
      final paths = FindingPaths.forRoots(packageRoot: project.packageRootPath, scanRoot: project.rootPath, files: project.files);
      result += paths.resolve(first.absolutePath, findSource: true).path.length;
    }
    return result;
  });
  measure('repeated_coverage_paths', () {
    var result = 0;
    for (var i = 0; i < ruleCount; i++) {
      final paths = FindingPaths(project);
      for (final file in project.files) {
        result += paths.relative(file.absolutePath).length;
      }
    }
    return result;
  });
  measure('frozen_rule_read_only', () {
    var result = 0;
    for (var i = 0; i < ruleCount; i++) {
      final report = frozen.check(project);
      if (report.hasFindings) {
        throw StateError('A known finding escaped the baseline.');
      }
      result += report.checkedCount;
    }
    return result;
  });
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert({
      'source_files': project.files.length,
      'rules_per_sample': ruleCount,
      'repeated_findings_per_sample': findingCount,
      'samples': 5,
      'checksum': checksum,
      'measurements': measurements,
    }),
  );
}

final class _MemoryStore implements FreezeBaselineStore {
  String? content;

  @override
  String get description => 'benchmark memory';

  @override
  String? read() => content;

  @override
  void write(String value) => content = value;
}
