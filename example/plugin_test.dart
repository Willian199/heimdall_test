import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

/// A policy an author can publish from a separate Dart package.
final class SourcePolicy extends HeimdallPlugin {
  /// Declares reusable source checks.
  const SourcePolicy() : super(name: 'Source policies');

  @override
  Iterable<HeimdallCheck> get rules => [
    Heimdall.code().shouldParse().check,
    Heimdall.code().shouldNotImportDartMirrors().check,
  ];
}

/// A ready-to-use composition that hides its child policies from consumers.
final class PackagePolicies extends CompositeHeimdallPlugin {
  /// Declares the package policy group.
  const PackagePolicies() : super(name: 'Package policies');

  @override
  Iterable<HeimdallPlugin> get plugins => const [SourcePolicy()];
}

// Run the Architecture group from the editor, or use dart test example/plugin_test.dart.
void main() {
  group('Architecture', () {
    final project = const HeimdallFileImporter().importPath();
    const PackagePolicies().check(project).assertNoFindings();
  });
}
