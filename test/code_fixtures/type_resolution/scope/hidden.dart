import 'dart:collection';
import 'dart:core' hide Iterable;

import 'first.dart' hide Root;

class Hidden extends Middle<int> {}

abstract class HiddenIterable extends ListBase<int> {}
