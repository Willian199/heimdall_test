typedef _Maybe<T> = T?;
typedef _Convert<X, Y> = Y Function(X);
typedef _Reversed<A, B> = _Pair<B, A>;

class _Pair<A, B> {
  _Pair(this.first, this.second);
  _Pair.named(this.first, this.second);
  final A first;
  final B second;
}

abstract class _Ops<T> {
  T operator -();
  String operator -(int n);
  T operator ~();
  T operator +(Object? n);
  T operator <(Object? n);
}

abstract class _Service<T> {
  T get value;
  T? get optional;
  int count(Object? input);
  T read();
  List<T> get items;
  T Function() get callback;
  R convert<R>(_Convert<T, R> transform);
}

late _Service<String>? _maybe;
late _Service<String> _service;
late _Ops<int> _ops;
late dynamic _any;
late _Maybe<int> _aliased;
late int? _nullable;
late Null _absent;
late bool _flag;
late Future<Future<int>> _nested;
late List<int> _numbers;
late List<_Service<String>>? _services;

String _label(int n) => '$n';
R _apply<T, R>(T value, R Function(T) fn) => fn(value);
R _adapt<T, R>(T value, _Convert<T, R> fn) => fn(value);
R _fromPair<R>((bool, {R item}) input) => input.item;

class Cases {
  final propertyChain = _maybe?.value.length;
  final callChain = _maybe?.read().length;
  final methodChain = _maybe?.value.toUpperCase();
  final indexChain = _maybe?.items[0];
  final invokeChain = _maybe?.callback();
  final indexStart = _services?[0].value.length;
  final assertedWithin = _maybe?.optional!.length;
  final assertedOutside = (_maybe?.optional)!.length;
  final argumentOnly = _service.count(_maybe?.value);
  final twoBranches = _maybe?.optional?.length;
  final parenthesized = (_maybe?.value).hashCode;
  final fallbackChain = _maybe?.value.length ?? 0;
  final aliasFallback = _aliased ?? 1;
  final nullFallback = _absent ?? 1;
  final nullableJoin = _flag ? _nullable : 0.5;
  final aliasJoin = _flag ? 0.5 : _aliased;
  final negated = -_ops;
  final inverted = ~_ops;
  final subtraction = _ops - 1;
  final dynamicArgument = _ops + _any;
  final comparison = _ops < 1;
  final regular = _apply(1, (n) => n + 1);
  final converted = _adapt(1, (n) => n + 1);
  final adapted = _service.convert((text) => text.length);
  final tearOff = _apply(1, _label);
  final mapped = _numbers.map(_label).first;
  final recordArgument = _fromPair((true, item: 1));
  final recordJoin = _flag ? (1, label: 'x') : (0.5, label: 'y');
  final joinedItem = (_flag ? (1, label: 'x') : (0.5, label: 'y')).$1;
  final aliasCtor = _Reversed(1, 'x').first;
  final aliasNamed = _Reversed.named(1, 'x').second;
  final asyncReturn = () async => await _nested;
  final awaitMember = () async => (await _nested).timeout(Duration.zero);
  final noReturn = () {}();
  final neverReturns = () {
    throw StateError('x');
  }();
}

abstract class Bounded<T extends _Service<int>> {
  T get source;
  late final boundedGetter = source.value;
  late final boundedMethod = source.read();
}
