import 'dart:collection' as collections show ListBase;
import 'dart:core' as core show int, Iterable, num;

class FilteredFields {
  late collections.ListBase<core.int> values;
}

core.Iterable<core.num> filteredControl(collections.ListBase<core.int> value) => value;
