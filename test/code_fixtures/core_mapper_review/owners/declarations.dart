class Parent<T> {
  Parent(this.payload);

  final T payload;

  T convert(T value) => value;
}

mixin Tagged {}

abstract interface class Contract<T> {
  T convert(T value);
}

class Child extends Parent<String> with Tagged implements Contract<String> {
  Child(this.count, super.payload, {required this.enabled});

  final int count;
  final bool enabled;
  late final copy = count;

  @override
  convert(value) => value;
}

class Neighbor {
  Neighbor(this.count);

  final String count;
  late final copy = count;
}

final List<dynamic> _items = [1];
final (String, dynamic) _record = ('value', 1);
final dynamic Function() _load = () => 1;

final knownLength = _items.length;
final knownName = _record.$1;
final exposedElement = _items.first;
final exposedIndex = _items[0];
final exposedRecord = _record.$2;
final exposedCall = _load();
