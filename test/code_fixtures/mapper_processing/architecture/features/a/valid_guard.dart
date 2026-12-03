import '../b/extensions.dart';
import '../c/model.dart';

class Consumer {
  String read(Object value) {
    if (value is Target) {
      return value.description;
    }
    return '';
  }
}
