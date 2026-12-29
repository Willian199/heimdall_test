class Pair<A, B> {
  Pair(this.first, {required this.second, required this.label});

  final A first;
  final B second;
  final String label;
}

dynamic _unknown() => 1;

final dynamicFirst = Pair(_unknown(), label: 'first', second: 1);
final dynamicSecond = Pair(1, label: 'second', second: _unknown());
final knownPair = Pair(1, second: 2, label: 'known');
final explicitPair = Pair<int, int>(1, label: 'explicit', second: _unknown());
