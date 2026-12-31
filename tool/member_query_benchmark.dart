import 'dart:io';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/mapper/processor/source_member_collector.dart';

/// Run from the package root with dart run tool/member_query_benchmark.dart.
/// Pass a source directory (e.g. lib) to measure complete rule checks on it.
/// Import and rule construction are outside the timed sections.
void main(List<String> args) {
  if (args.isNotEmpty) {
    _benchmarkRules(args.single);
    return;
  }

  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/member_queries');
  stdout
    ..writeln('median microseconds per evaluation (7 samples)')
    ..writeln('names\tfields\tstatic calls\tmapper');

  for (final size in [32, 128, 512]) {
    final owner = project.typeDeclarations.singleWhere((item) => item.name == 'Batch$size');
    final member = owner.members.singleWhere((item) => item.name == 'consume');
    final fields = List.generate(size, (index) => 'f$index');
    final calls = List.generate(size, (index) => 'absent$index');
    final access = Heimdall.methods().should().accessAllFields(fields).condition;
    final staticCalls = Heimdall.methods().should().callNoStaticMethods('Sink', calls).condition;

    final fieldTime = _median(() => access.evaluate(member, project).passed);
    final callTime = _median(() => staticCalls.evaluate(member, project).passed);
    final mapperTime = _median(() => const SourceMemberCollector().collectMembers(owner).length == size + 1);
    stdout.writeln('$size\t$fieldTime\t$callTime\t$mapperTime');
  }
}

void _benchmarkRules(String path) {
  final project = const HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions.none()).importPath(path);
  final names = List.generate(32, (index) => 'absent$index');
  final rules = {
    'public methods': Heimdall.methods().should().bePublic(),
    'file constructor': Heimdall.files().should().notDeclareConstructor(name: 'absent'),
    'class constructor': Heimdall.classes().should().notDeclareConstructor(name: 'absent'),
    'file parameters': Heimdall.files().should().receiveNoParameters(names),
    'constructor calls': Heimdall.methods().should().notCallConstructor('Absent'),
    'field accesses': Heimdall.methods().should().accessNoFields(names),
    'static calls': Heimdall.methods().should().callNoStaticMethods('Sink', names),
    'file static calls': Heimdall.files().should().callNoStaticMethods('Sink', names),
  };

  stdout.writeln('median us/check (7 samples)\tchecked\tfindings\trule');
  for (final entry in rules.entries) {
    final rule = entry.value;
    final expected = rule.check(project);
    final time = _median(() {
      final result = rule.check(project);
      return result.checkedCount == expected.checkedCount && result.findings.length == expected.findings.length;
    });
    stdout.writeln('$time\t${expected.checkedCount}\t${expected.findings.length}\t${entry.key}');
  }
}

String _median(bool Function() evaluate) {
  int sample(int iterations) {
    final timer = Stopwatch()..start();
    for (var i = 0; i < iterations; i++) {
      if (!evaluate()) {
        throw StateError('Incorrect result during measurement');
      }
    }
    return timer.elapsedMicroseconds;
  }

  // Allow the JIT to optimize both the first workload and later, larger inputs.
  final warmup = Stopwatch()..start();
  while (warmup.elapsedMilliseconds < 250) {
    sample(1);
  }
  var iterations = 1;
  while (iterations < 65536 && sample(iterations) < 20000) {
    iterations *= 2;
  }
  final times = List.generate(7, (_) => sample(iterations))..sort();
  return (times[3] / iterations).toStringAsFixed(2);
}
