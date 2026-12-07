import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';

/// A reusable policy represented by a native test group.
///
/// Extend this class in a policy package and declare checks using the public DSL:
/// ```dart
/// final class SourcePolicy extends HeimdallPlugin {
///   SourcePolicy() : super(name: 'Source policies');
///
///   @override
///   Iterable<HeimdallCheck> get rules => [
///     Heimdall.code().shouldParse().check,
///     Heimdall.code().shouldNotImportDartMirrors().check,
///   ];
/// }
/// ```
abstract class HeimdallPlugin {
  /// Creates a plugin with a readable group [name].
  const HeimdallPlugin({required this.name});

  /// Native test group name.
  final String name;

  /// Checks to register, in declaration order, without evaluating them.
  Iterable<HeimdallCheck> get rules;

  /// Validates and snapshots this policy using the supplied project instance.
  ///
  /// Does not import sources, evaluate checks or register tests. Call the plan's
  /// `assertNoFindings()` in the declaration phase of the suite (usually `main`)
  /// to register one native group per plugin and one native test per check.
  @nonVirtual
  HeimdallPluginPlan check(HeimdallProject project) => HeimdallPluginPlan(this, project);
}
