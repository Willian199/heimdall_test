import '../b/extensions.dart';
import '../c/model.dart';

class Consumer {
  String read(dynamic value, dynamic other) {
    if (value is Target) {
      value = other;
      return value.description as String;
    }
    return '';
  }
}
