import 'dart:async' as async;
import 'dart:core';
import 'dart:core' as core;

class List<T> {}

class Map<K, V> {}

class Set<T> {}

class Iterable<T> {}

class Stream<T> {}

class Future<T> {}

class FutureOr<T> {}

class Never {}

class StackTrace {}

class Enum {}

class Record {}

enum Signal { ready }

abstract class _Sequence<X, Y> implements core.Iterable<Y> {}

abstract class _Events<X, Y> implements async.Stream<X> {}

abstract class _Pending<X, Y> implements async.Future<Y> {}

abstract class _Indirect<T> implements _Pending<bool, T> {}

typedef Pending<T> = _Indirect<T>;
typedef Either<T> = async.FutureOr<T>;

late _Sequence<bool, int> _sequence;
late _Events<String, bool> _events;
late Pending<int>? _pending;
late async.Future _raw;
late Future<int> _local;
late FutureOr<int> _localUnion;
late bool _flag;
late Never? _absent;

class Contracts {
  final emptyList = [];
  final emptyMap = {};
  final typedSet = <int>{};
  final typedMap = <String, int>{};
  final copied = [..._sequence];
  final loop = [for (final item in _sequence) item];
  final syncValues = () sync* {
    yield* _sequence;
  }();
  final asyncValues = () async* {
    yield* _events;
  }();
  final asyncLoop = () async* {
    await for (final item in _events) {
      yield item;
    }
  }();
  final awaited = () async => await _pending;
  final rawAwait = () async => _raw;
  final localAwait = () async => _local;
  final localUnion = () async => _localUnion;
  final trace = () {
    try {
      throw StateError('test');
    } catch (_, stack) {
      return stack;
    }
  }();
  final bottomJoin = _flag ? 1 : throw StateError('test');
  final localJoin = _flag ? _absent : 1;
  late final assertedNull = null!;
  final shape = (1, label: 'ok');
  late Signal signal;
  late Either<int?> union;
  late async.Future<int?> nullableValue;
  late async.Future<int>? nullableFuture;
  late T Function<T extends num>(T, {required String label}) callable;
}
