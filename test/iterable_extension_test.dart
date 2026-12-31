import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  test('firstOrNull consumes a generator once and stops at its first item', () {
    var starts = 0;

    Iterable<int> values() sync* {
      starts++;
      yield 42;

      throw StateError('The second item must not be requested.');
    }

    expect(values().firstOrNull, 42);
    expect(starts, 1);
  });

  test('firstOrNull preserves empty and nullable first items', () {
    expect(const <int>[].firstOrNull, isNull);
    expect(const <int?>[null, 42].firstOrNull, isNull);
  });
}
