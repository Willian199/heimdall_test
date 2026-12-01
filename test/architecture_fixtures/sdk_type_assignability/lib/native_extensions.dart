import 'dart:collection';
import 'dart:typed_data';

typedef Bytes = Uint8List;

abstract class NativeList extends ListBase<int> {}

extension ShadowedLength on Iterable<int> {
  int get length => -1;
}

int lengthThroughAlias(Bytes values) => values.length;
int inheritedLength(NativeList values) => values.length;
