import 'package:heimdall_test/src/util/enum/dynamic_status.dart';
import 'package:meta/meta.dart';

/// A dynamic component dominates unknown or known components.
@internal
DynamicStatus combineStatuses(Iterable<DynamicStatus> values) {
  var result = DynamicStatus.known;

  for (final value in values) {
    if (value == DynamicStatus.dynamicType) {
      return value;
    }

    if (value == DynamicStatus.unknown) {
      result = value;
    }
  }

  return result;
}
