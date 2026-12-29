import 'package:review/first.dart'
    // Both alternatives must count as one external import.
    if (dart.library.io) 'package:other/src/io.dart'
    if (dart.library.html) 'package:other/src/html.dart';

export 'first.dart' if (dart.library.io) 'missing.dart';

class Last {
  Last();

  void finish() {}
}
