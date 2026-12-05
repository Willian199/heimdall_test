import 'dart:async';

class Fields {
  static List<int>? nullableValues;
  static final values = <int>[1];

  final nullableIndex = nullableValues?[0];
  final ordinaryIndex = values[0];
  final nullableElement = <int?>[null][0];

  final partialReturn = (bool flag) {
    if (flag) return 1;
  };
  final asyncPartialReturn = (bool flag) async {
    if (flag) return 1;
  };
  final completeReturn = (bool flag) {
    if (flag) return 1;
    return 2;
  };
  final throwingBranch = (bool flag) {
    if (flag) return 1;
    throw StateError('no value');
  };
  final localPartialReturn = (() {
    local(bool flag) {
      if (flag) return 1;
    }

    return local;
  })();

  final spreadGenerator = () sync* {
    yield* <int>[1, 2];
  };
  final mixedGenerator = () sync* {
    yield 1;
    yield* <int>[2];
  };
  final inheritedGenerator = () sync* {
    yield* IntValues();
  };
  final asyncSpreadGenerator = () async* {
    yield* Stream<int>.value(1);
  };
  final asyncMixedGenerator = () async* {
    yield 1;
    yield* Stream<int>.value(2);
  };
  final futureGenerator = () async* {
    yield Future<int>.value(1);
  };
}

class IntValues extends Iterable<int> {
  @override
  Iterator<int> get iterator => <int>[1].iterator;
}
