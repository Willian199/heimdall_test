import 'mark.dart';
import 'mark.dart' as p;

@Mark.named()
class Named {}

@Mark<int>.named()
class GenericNamed {}

@Alias.named()
class Aliased {}

@p.Mark()
class Prefixed {}

@p.Mark.named()
class PrefixedNamed {}

@p.Mark<int>.named()
class PrefixedGeneric {}

class StaticCalls {
  static void target() {}
  static void unqualifiedStatic() {
    target();
  }

  void unqualifiedInstance() {
    target();
  }

  void local() {
    void target() {}
    target();
  }

  void shadow(void Function() target) {
    target();
  }
}

bool get flag => DateTime.now().second.isEven;

class Box {
  const Box.named();
}

class GenericBox<T> {
  GenericBox.named(T value);
}

double number = 1;
num? optionalNumber;
int? maybeInt;
int? nullableInt;
T inputType<T>(void Function(T) callback) => throw StateError('probe');
T fromNullable<T>(T? value) => throw StateError('probe');
void acceptsInt(int value) {}
T nullableListInput<T>(List<T?> value) => throw StateError('probe');
T inputBound<T extends num>(void Function(T) callback) => throw StateError('probe');

class Holder<T> {
  Holder(T? value);
}

void takesInt(int v) {}

class SmallCounter extends Counter {}

class Counter {
  SmallCounter operator +(num other) => SmallCounter();
  SmallCounter operator -(Object other) => SmallCounter();
}

Counter counter = Counter();
T reversed<T>(T Function(T) callback, T value) => value;
R reversedMap<T, R>(R Function(T) callback, T value) => callback(value);

T fromNullableRecord<T>((T?, String) value) => throw StateError('probe');
T fromNullableFuture<T>(Future<T?> value) => throw StateError('probe');

T fromNamedConsumer<T>(void Function({required T value}) callback) => throw StateError('probe');
T fromOptionalConsumer<T>(void Function([T value]) callback) => throw StateError('probe');
void consumeNamed({required int value}) {}
void consumeOptional([int value = 1]) {}

class Choice<T> {
  Choice(T Function(T) callback, T value);
}

class Small extends Big {}

class Big {
  Small operator +(int value) => Small();
  Small operator -(int value) => Small();
}

class Access {
  Big get value => Big();
  set value(Big v) {}
  Big operator [](int index) => Big();
  void operator []=(int index, Big v) {}
}

Access access = Access();
num integer = 2;

int? nullableInteger;

Big big = Big();

class Custom<T> {
  Derived<T> operator *(String other) => Derived<T>();
  Derived<T> operator /(String other) => Derived<T>();
  Derived<T> operator ~/(String other) => Derived<T>();
  Derived<T> operator %(String other) => Derived<T>();
  Derived<T> operator ^(String other) => Derived<T>();
  Derived<T> operator &(String other) => Derived<T>();
  Derived<T> operator |(String other) => Derived<T>();
  Derived<T> operator <<(String other) => Derived<T>();
  Derived<T> operator >>(String other) => Derived<T>();
  Derived<T> operator >>>(String other) => Derived<T>();
  T operator <(String other) => throw StateError('probe');
  T operator ~() => throw StateError('probe');
  T operator -() => throw StateError('probe');
}

class Derived<T> extends Custom<T> {}

Custom<bool> custom = Custom<bool>();

T consumeAndReturn<T>(void Function(T) consume, T value) => value;
void acceptNumber(num value) {}
int count = 0;

class Samples {
  final narrowerValue = consumeAndReturn(acceptNumber, 1);
  final numericIncrement = ++count;
  final doubleIncrement = ++number;
  final plainAssignment = (integer = 1);
  final conditionalFunction = flag ? (() => 1) : null;
  final multiply = (custom *= 'key');
  final divide = (custom /= 'key');
  final truncate = (custom ~/= 'key');
  final modulo = (custom %= 'key');
  final xor = (custom ^= 'key');
  final and = (custom &= 'key');
  final or = (custom |= 'key');
  final shiftLeft = (custom <<= 'key');
  final shiftRight = (custom >>= 'key');
  final unsigned = (custom >>>= 'key');
  final compare = custom < 'key';
  final invert = ~custom;
  final negate = -custom;

  final addition = (number += 1);
  final coalesce = (optionalNumber ??= 1);
  final compoundDivision = (integer /= 2);
  final compoundCustom = (big += 1);
  final compoundIndex = (access[0] += 1);
  final compoundGetter = (access.value += 1);
  final prefixIncrement = ++counter;
  final prefixDecrement = --counter;
  final prefixIndex = ++access[0];
  final prefixGetter = ++access.value;
  final explicitNew = new Box.named();
  final explicitConst = const Box.named();
  final explicitNamedGeneric = new GenericBox.named(1);
  final inferredInputTearoff = inputType(acceptsInt);
  final inferredInputClosure = inputType((int value) {});
  final inputBoundValue = inputBound(takesInt);
  final namedConsumer = fromNamedConsumer(consumeNamed);
  final optionalConsumer = fromOptionalConsumer(consumeOptional);
  final inferredNullable = fromNullable(maybeInt);
  final nestedNullableInput = nullableListInput([nullableInt]);
  final recordNullableInference = fromNullableRecord((nullableInteger, 'x'));
  final futureNullableInference = fromNullableFuture(Future<int?>.value(1));
  final nullableConstructor = Holder(nullableInt);
  final inferenceOrder = reversed((value) => value, 1);
  final inferenceOrderMethod = reversedMap((value) => value.toString(), 1);
  final constructorOrder = Choice((value) => value, 1);
  final functionJoin = flag ? (() => 1) : (() => 'text');
  final functionList = [() => 1, () => 'text'];
  final closureInputJoin = flag ? ((int x) => x) : ((String x) => x);
  final closureOptionalJoin = flag ? (([int x = 1]) => x) : (([double x = 1]) => x);
  final closureNamedJoin = flag ? (({int x = 1}) => x) : (({double x = 1}) => x);
  final functionGeneric = flag ? (<T>(T value) => value) : (<T>(T value) => [value]);
  final recordBranch = flag ? (1, () => 1) : (2, () => 's');
  final functionValuedMap = {'a': () => 1, 'b': () => 's'};
  final functionMapKey = {() => 1: 1, () => 's': 2};
  final nullElement = [?null];
  final nullMapKey = {?null: 1};
  final nullMapValue = {'key': ?null};
  final nullAwareSet = {?null};
  final nullAwareMixedList = [1, ?null];
  final nullAwareRecordList = [(1,), ?null];
  final promotedReturn = (Object value) {
    if (value is String) return value;
    return '';
  };
  final promotedNull = (String? value) {
    if (value == null) return '';
    return value;
  };
  final promotedCast = (Object value) {
    value as String;
    return value;
  };
  final promotedConditional = (Object value) => value is String ? value : '';
  final promotedTypeParameter = <T extends Object>(T? value) {
    if (value == null) throw StateError('stop');
    return value;
  };
  final promotedList = (Object value) {
    if (value is String) return [value];
    return [''];
  };
  final promotedRecord = (Object value) {
    if (value is String) return (value,);
    return ('',);
  };
  final postfix = counter++;
  final postfixMinus = counter--;
  final prefixed = new p.Mark.named();
  final generic = const p.Mark<int>.named();
  final alias = const Alias.named();
  final readsAcrossWrite = (Object value, Object replacement) {
    if (value is! String) throw StateError('Expected text');
    return (value, value = replacement, value);
  };

  final independentPromotions = (Object first, Object second, Object replacement) {
    if (first is! String) throw StateError('Expected text');
    if (second is! int) throw StateError('Expected number');
    first = replacement;
    return (first, second);
  };

  final reassigned = (Object value, Object replacement) {
    if (value is String) {
      value = replacement;
      return value;
    }
    return '';
  };
  final shadowed = (Object value, Object replacement) {
    if (value is String) {
      final value = replacement;
      return value;
    }
    return '';
  };
}
