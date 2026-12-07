import 'package:heimdall_test/heimdall_test.dart';

/// A custom check or a check with native test metadata.
///
/// DSL checks can be listed directly, without this wrapper. Use this declaration
/// for a callback without a description, or to configure skip, retry or timeout.
final class HeimdallPluginRule extends HeimdallCheck {
  /// Creates a named check without running [check].
  const HeimdallPluginRule({
    required String name,
    required super.check,
    this.skip,
    this.retry,
    this.timeout,
  }) : super(description: name);

  /// Adds native test metadata without repeating an existing check's name.
  HeimdallPluginRule.fromCheck(
    HeimdallCheck check, {
    this.skip,
    this.retry,
    this.timeout,
  }) : super(description: check.description, check: check.call);

  /// Explicit reason for a native skip; null means the check is enabled.
  final String? skip;

  /// Native retry count, or null to inherit the framework configuration.
  final int? retry;

  /// Native timeout, or null to inherit the framework configuration.
  ///
  /// Synchronous work blocking the isolate cannot be interrupted preemptively.
  final Duration? timeout;
}
