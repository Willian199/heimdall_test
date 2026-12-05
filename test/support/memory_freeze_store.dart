import 'package:heimdall_test/heimdall_test.dart';

final class MemoryFreezeStore implements FreezeBaselineStore {
  String? content;
  int writes = 0;

  @override
  String get description => 'memory baseline';

  @override
  String? read() => content;

  @override
  void write(String value) {
    content = value;
    writes++;
  }
}
