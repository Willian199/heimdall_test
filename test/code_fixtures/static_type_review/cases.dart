import 'dart:async' as async;

import 'bridge.dart' as bridge;
import 'first.dart' as first;
import 'second.dart' as other;

class Box<T> {
  Box(this.value);
  final T value;
}

typedef IntBox = Box<int>;
IntBox makeBox() => Box(1);

class GenericHolder<T> {
  U identity<U>(U value) => value;
  T shadow<T>(T value) => value;
}

@bridge.mark
class FromConstant {}

class Fields {
  final aliasMember = makeBox().value;
  final shadowedGeneric = GenericHolder<int>().shadow('hello');
  final localTearOff = (() {
    int local() => 1;
    return local;
  })();
  final inferredLocalTearOff = (() {
    local() => 1;
    return local;
  })();
  final dynamicCall = (() {
    dynamic function = (int value) => value;
    return function(1);
  })();
  final callbackParameter = ((int value) => (() => value)())(1);
  final decimal = 1 + 2.0;
  final conditionalCollection = [if (true) 1];
  final siblings = true ? Left() : Right();
  final forwardBounds = ForwardBounds();
  final nullableAwait = (() async {
    async.Future<int>? pending;
    return await pending;
  })();
  final subtypeAwait = (() async => await WrappedFuture())();
  void legacy(void callback(int value)) {}
  void modern(void Function(int) callback) {}
}

void legacy(void callback(int value)) {}
void modern(void Function(int) callback) {}

class Parent<T> {
  Parent(this.value);
  final T value;
}

class Child extends Parent<int> {
  Child(super.value);
}

class Future<T> {
  Future(this.value);
  final T value;
}

class CustomFutureFields {
  final future = Future(1);
  final awaited = (() async => await Future(1))();
}

async.Future<Future<int>> compilerFuture() => CustomFutureFields().awaited;
async.Future<int?> compilerNullable() => Fields().nullableAwait;
async.Future<int> compilerSubtype() => Fields().subtypeAwait;
Root compilerSiblings() => Fields().siblings;

class WrappedFuture implements async.Future<int> {
  @override
  async.Future<R> then<R>(async.FutureOr<R> Function(int) onValue, {Function? onError}) => async.Future<int>.value(1).then(onValue, onError: onError);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// Keep both constructor annotation types visible for qualified comparisons.
@first.Mark<first.Token>()
class DirectFirst {}

@other.Mark<other.Token>()
class DirectSecond {}

class Root {}

class Left extends Root {}

class Right extends Root {}

class ForwardBounds<T extends U, U extends num> {}

abstract class FirstContract {
  Object load();
  void accept(int value);
}

abstract class SecondContract {
  num load();
  void accept(num value);
}

class Combined implements FirstContract, SecondContract {
  @override
  load() => 1;
  @override
  void accept(value) {}
}
