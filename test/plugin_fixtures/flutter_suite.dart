// Run explicitly with Flutter and its package configuration, not dart test.
import 'package:flutter_test/flutter_test.dart' as native;
import 'package:heimdall_test/heimdall_test.dart';
import 'package:policy_author/plugin_test.dart';

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/importer_fixtures/basic_project');
  var setupRan = false;
  native.group('Flutter consumer', () {
    native.setUp(() => setupRan = true);
    native.tearDown(() => setupRan = false);
    // The temporary validation configuration exposes the existing example as
    // another package, exercising public inheritance without an auxiliary app.
    const PackagePolicies().check(project).assertNoFindings();
    _Policy('Source', [
      Heimdall.code().shouldParse().check,
      Heimdall.code().shouldNotImportDartMirrors().check,
      HeimdallPluginRule(
        name: 'shares Flutter setup',
        check: (received) {
          if (!setupRan || !identical(received, project)) {
            throw StateError('Native Flutter setup or project identity was lost.');
          }
          return const HeimdallReport(description: 'Flutter integration', checkedCount: 1, findings: []);
        },
      ),
    ]).check(project).assertNoFindings();
    native.test('manual test', () => native.expect(setupRan, native.isTrue));
  });
}

final class _Policy extends HeimdallPlugin {
  const _Policy(String name, this.rules) : super(name: name);

  @override
  final Iterable<HeimdallCheck> rules;
}
