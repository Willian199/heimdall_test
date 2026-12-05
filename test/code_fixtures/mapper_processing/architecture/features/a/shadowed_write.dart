import '../b/extensions.dart';
import '../c/model.dart';

class Consumer {
  String read(Object value) {
    if (value is Target) {
      void unused() {
        var value = 1;
        value++;
      }

      return value.description;
    }
    return '';
  }
}
