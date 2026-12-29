import '../api/getter.dart' as split;
import '../api/late_variable.dart' as local;

class Writer {
  void write() {
    split.value = 42;
  }
}

class Reader {
  int read() => split.value;
}

class Updater {
  void update() {
    split.value++;
  }
}

class LateWriter {
  void write() {
    local.token = 42;
  }
}
