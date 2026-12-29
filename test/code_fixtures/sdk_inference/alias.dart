class _Index<X, Y> {
  X operator [](int i) => throw StateError('empty');
}

typedef Map<X, Y> = _Index<X, Y>;
late Map<int, dynamic> _a;
late Map<dynamic, int> _b;
final aliasReturnsInt = () => _a[0];
final aliasReturnsDynamic = () => _b[0];
