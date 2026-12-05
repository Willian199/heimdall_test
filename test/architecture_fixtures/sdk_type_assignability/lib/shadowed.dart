import 'dart:core' as core;
import 'dart:typed_data';

class int {}

class ShadowedFields {
  late Uint8List shadowedBytes;
  late core.List<int> localItems;
}

core.List<core.int> byteControl(Uint8List value) => value;
core.bool rejectsLocalItems() => Uint8List(0) is core.List<int>;
