# Plugins and native tests

- Extend `HeimdallPlugin` and implement `Iterable<HeimdallCheck> get rules`.
- List `Heimdall.code().shouldParse().check` directly. The DSL supplies the name.
- Extend `CompositeHeimdallPlugin` and implement `plugins` to combine policies.
- Each plugin occurrence is a native `group`. Each rule is a native `test`.
- Prepare the project outside plugins and register them in a named `group` inside `main` to expose an editor Run action.

`plugin.check(project).assertNoFindings()` validates and snapshots declarations, then registers their native groups and tests through `package:test`. It does not evaluate the rules before registration. The runner invokes each callback using the exact project instance and asserts the original report. Do not put the registration inside `test`, `setUp` or `setUpAll`.

`HeimdallPluginRule` adapts custom callbacks returning reports. Use `HeimdallPluginRule.fromCheck(existingCheck, skip: 'reason')` for metadata without duplicating a DSL description. Optional `retry` and `timeout` (`Duration`) map to native per-test settings. An unconfigured check inherits the framework settings.

`rule.check` is a named callable object. `rule.check(project)` still evaluates a single rule immediately. Use `rule.check.call` when explicitly passing a function. Frozen checks keep their own baseline evaluation. The old plugin/runner API has been removed.

VS Code static discovery cannot enumerate the facade's rules before execution. Dynamic runner events retain the native tree. Interactive UI/debug validation is still pending. See `example/plugin_test.dart` for runnable public-API authorship and consumption.
