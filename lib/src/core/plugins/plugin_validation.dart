import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';

/// Declaration-time validation shared by plugin planning.
@internal
abstract final class PluginValidation {
  static final _controlCharacters = RegExp(r'[\x00-\x1f\x7f-\x9f\u2028\u2029]');

  /// Rejects empty, padded and multiline names without silently normalizing them.
  static void name(String value, String origin) {
    if (value.isEmpty || value.trim() != value || _controlCharacters.hasMatch(value)) {
      throw ArgumentError.value(value, origin, 'must contain text without surrounding whitespace or control characters');
    }
  }

  /// Validates optional native test metadata before any registration occurs.
  static void metadata(HeimdallPluginRule rule, String origin) {
    if (rule.skip case final reason?) {
      name(reason, '$origin.skip');
    }
    if (rule.retry case final retry? when retry < 0) {
      throw ArgumentError.value(retry, '$origin.retry', 'must not be negative');
    }
    if (rule.timeout case final timeout? when timeout <= Duration.zero) {
      throw ArgumentError.value(timeout, '$origin.timeout', 'must be positive');
    }
  }
}
