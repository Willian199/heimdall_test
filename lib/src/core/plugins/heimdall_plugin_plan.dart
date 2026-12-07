import 'dart:collection';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/core/plugins/plugin_validation.dart';
import 'package:test/scaffolding.dart' as native;

/// A validated snapshot ready to declare native groups and tests.
///
/// A plan holds the supplied project, not reports. Checks execute only when the
/// runner invokes their individual test bodies, including on retries.
final class HeimdallPluginPlan {
  /// Validates and snapshots [plugin] without evaluating any of its checks.
  HeimdallPluginPlan(HeimdallPlugin plugin, HeimdallProject project) : _root = _PluginPlanner().build(plugin), _project = project;

  final _PluginGroup _root;
  final HeimdallProject _project;
  bool _registered = false;

  /// Registers native groups and one native test per declared check.
  ///
  /// Call during suite declaration, after preparing the project, never inside a
  /// test or a setup hook. Returning means registration finished; the runner
  /// determines the outcomes later. Registering the same plan twice is an error.
  void assertNoFindings({bool verbose = false}) {
    if (_registered) {
      throw StateError('This plugin plan has already registered its tests.');
    }
    _registered = true;
    _register(_root, verbose: verbose);
  }

  void _register(_PluginGroup node, {required bool verbose}) {
    native.group(node.name, () {
      for (final child in node.children) {
        _register(child, verbose: verbose);
      }
      for (final rule in node.rules) {
        native.test(
          rule.name,
          () {
            rule.check(_project).assertNoFindings(verbose: verbose);
          },
          skip: rule.skip,
          retry: rule.retry,
          timeout: rule.timeout == null ? null : native.Timeout(rule.timeout),
        );
      }
    });
  }
}

final class _PluginPlanner {
  final _groups = HashMap<HeimdallPlugin, _PluginGroup>.identity();
  final _active = HashSet<HeimdallPlugin>.identity();

  _PluginGroup build(HeimdallPlugin plugin) {
    final root = _snapshot(plugin, 'plugin');
    _validateFullNames(root, const [], 'plugin', {});
    return root;
  }

  _PluginGroup _snapshot(HeimdallPlugin plugin, String origin) {
    if (_active.contains(plugin)) {
      throw ArgumentError('Plugin cycle at $origin ("${plugin.name}").');
    }
    if (_groups[plugin] case final existing?) {
      return existing;
    }
    PluginValidation.name(plugin.name, '$origin.name');
    _active.add(plugin);
    try {
      final children = <_PluginGroup>[];
      final rules = <_PlannedRule>[];
      if (plugin is CompositeHeimdallPlugin) {
        final declarations = List<HeimdallPlugin>.of(plugin.plugins);
        if (declarations.isEmpty) {
          throw ArgumentError('Composite plugin "$origin: ${plugin.name}" has no children.');
        }
        for (var index = 0; index < declarations.length; index++) {
          children.add(_snapshot(declarations[index], '$origin.plugins[$index]'));
        }
      } else {
        final declarations = List<HeimdallCheck>.of(plugin.rules);
        if (declarations.isEmpty) {
          throw ArgumentError('Plugin "$origin: ${plugin.name}" has no rules.');
        }
        for (var index = 0; index < declarations.length; index++) {
          final check = declarations[index];
          final description = check.description;
          final ruleOrigin = '$origin.rules[$index]';
          PluginValidation.name(description, '$ruleOrigin.description');
          final metadata = check is HeimdallPluginRule ? check : null;
          if (metadata != null) {
            PluginValidation.metadata(metadata, ruleOrigin);
          }
          rules.add(
            _PlannedRule(
              name: description,
              check: check.call,
              skip: metadata?.skip,
              retry: metadata?.retry,
              timeout: metadata?.timeout,
            ),
          );
        }
      }
      final group = _PluginGroup(plugin.name, children, rules);
      _groups[plugin] = group;
      return group;
    } finally {
      _active.remove(plugin);
    }
  }

  void _validateFullNames(_PluginGroup node, List<String> parents, String origin, Map<String, String> seen) {
    final path = [...parents, node.name];
    for (var index = 0; index < node.children.length; index++) {
      _validateFullNames(node.children[index], path, '$origin.plugins[$index]', seen);
    }
    for (var index = 0; index < node.rules.length; index++) {
      final segments = [...path, node.rules[index].name];
      final fullName = segments.join(' ');
      final ruleOrigin = '$origin.rules[$index] (${segments.join(' > ')})';
      if (seen[fullName] case final previous?) {
        throw ArgumentError('Duplicate native test name "$fullName": $previous and $ruleOrigin.');
      }
      seen[fullName] = ruleOrigin;
    }
  }
}

final class _PluginGroup {
  _PluginGroup(this.name, List<_PluginGroup> children, List<_PlannedRule> rules)
    : children = List.unmodifiable(children),
      rules = List.unmodifiable(rules);

  final String name;
  final List<_PluginGroup> children;
  final List<_PlannedRule> rules;
}

final class _PlannedRule {
  const _PlannedRule({required this.name, required this.check, this.skip, this.retry, this.timeout});

  final String name;
  final HeimdallReport Function(HeimdallProject) check;
  final String? skip;
  final int? retry;
  final Duration? timeout;
}
