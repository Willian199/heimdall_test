import 'dart:collection';

late List _raw;
late SplayTreeMap<String, dynamic> _tree;
late HashMap<dynamic, int> _typed;
late HashSet<int> _set;
late Queue<int> _queue;
late _Custom<dynamic, int> _custom;
late _Custom<int, dynamic> _concrete;
late _Bounded _bounded;

abstract class _Custom<T, U> implements Set<U> {
  T operator [](int index);
}

abstract class _Bounded<T extends num> {
  T operator [](int index);
}

final rawIndex = () => _raw[0];
final treeIndex = () => _tree['key'];
final concreteIndex = () => _typed[0];
final setLookup = () => _set.lookup(1);
final queueFirst = () => _queue.first;
final customIndex = () => _custom[0];
final concreteCustomIndex = () => _concrete[0];
final boundedIndex = () => _bounded[0];
