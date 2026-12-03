import 'package:heimdall_test/src/core.dart';

/// Provides a named group of Heimdall rules.
///
/// Plugins let applications or packages publish reusable architecture checks.
/// [HeimdallRunner] obtains [rules] for each run and executes them against the
/// same imported project. Implementations should return rules in their desired
/// execution order.
abstract interface class HeimdallRulePlugin {
  /// Human-readable plugin name.
  ///
  /// An organizational label; the runner does not add it to report descriptions
  /// or use it to deduplicate plugins.
  String get name;

  /// Rules exposed by this plugin.
  ///
  /// Called when the runner executes the plugin, rather than when it is
  /// registered. An empty iterable contributes no reports.
  Iterable<PluginRule> rules();
}

/// Named executable rule registered by a [HeimdallRulePlugin].
final class PluginRule {
  /// Creates a plugin rule from [name] and a project check callback.
  const PluginRule(this.name, this.check);

  /// Human-readable rule name.
  ///
  /// The runner returns the callback's report unchanged. To give that report a
  /// custom description, call `as(...)` on the rule inside [check].
  final String name;

  /// Runs the rule against an imported project.
  ///
  /// Return a report to let the runner collect all rule results. Calling
  /// `assertNoFindings()` inside the callback can stop the run before later rules
  /// execute. Exceptions from this callback propagate through the runner.
  final HeimdallReport Function(HeimdallProject project) check;
}

/// Combines several plugins into one plugin surface.
///
/// Child rules are flattened in plugin order, preserving each child's rule
/// order. Names are not made unique, and repeated child plugins or rules are
/// not deduplicated.
final class CompositeHeimdallPlugin implements HeimdallRulePlugin {
  /// Creates a composite plugin with [name] and child [plugins].
  const CompositeHeimdallPlugin(this.name, this.plugins);

  @override
  final String name;

  /// Plugins whose rules are exposed by this composite.
  final List<HeimdallRulePlugin> plugins;

  @override
  Iterable<PluginRule> rules() => plugins.expand((plugin) => plugin.rules());
}

/// Executes plugin rules against a project.
///
/// Execution is synchronous and sequential. Reports containing findings do not
/// stop the run; an exception from a plugin or rule does. The runner returns
/// reports without asserting them, so callers must assert the results to enforce
/// the rules in tests.
final class HeimdallRunner {
  /// Creates a runner for [plugins].
  const HeimdallRunner(this.plugins);

  /// Plugins to execute.
  final List<HeimdallRulePlugin> plugins;

  /// Runs all plugin rules and returns their reports in plugin order.
  ///
  /// Each callback receives [project]. Within each plugin, rules run in the
  /// order returned by `rules()`. The same callback registered twice runs twice.
  /// With no plugins or no rules, returns an empty list rather than a finding.
  List<HeimdallReport> run(HeimdallProject project) {
    return [
      for (final plugin in plugins)
        for (final rule in plugin.rules()) rule.check(project),
    ];
  }
}
