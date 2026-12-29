import 'dart:async';
import 'model.dart' as dep;

class Token {}

typedef Maybe<T> = T?;
typedef MaybeList = List<Token?>?;
typedef MaybeCallback = Token? Function()?;
typedef MaybeRecord = (Token?,)?;
typedef Identity<T> = T Function<T>(T);

T echo<T>(T value) => value;
T unwrap<T>(FutureOr<T> value) => throw UnimplementedError();
Future<Token> later() async => Token();

Token? input() => Token();
MaybeList items() => [null];
MaybeCallback action() => input;
MaybeRecord recordValue() => (null,);
dep.Maybe external() => dep.Token();
dynamic opaque() => input;
FutureOr<Token?> futureValue() => Token();
FutureOr<Null> nullValue() => Future<Null>.value();
FutureOr<Never?> bottomValue() => Future<Never?>.value();

class Holder<T> {
  Holder(this.value);

  final T value;
  late final asserted = value!;
  late final callback = () => value!;
}

class Values {
  final plain = input()!;
  final fromFuture = unwrap(later());
  final fromUnion = unwrap(futureValue());
  final fromImmediate = unwrap(Token());
  Identity<int> identity = echo;
  late final shadowed = identity<Token>(Token());
  final alias = (input() as Maybe<Token>)!;
  final imported = external()!;
  final list = items()!;
  final element = items()![0];
  final callbackValue = action()!;
  final callbackResult = action()!();
  final record = recordValue()!;
  final recordItem = recordValue()!.$1;
  final fromGeneric = Holder<Token?>(input()).asserted;
  final fromInvocation = Holder<Token?>(input()).callback();
  final genericCallback = (<T>(T value) => value!)<Token?>(input());
  final dynamicBang = opaque()!;
  final dynamicCall = opaque()!();
  final dynamicAccess = opaque()!.property;
  final neverBang = null!;
  final negated = !false;
  final assertedUnion = futureValue()!;
  final assertedNull = nullValue()!;
  final assertedBottom = bottomValue()!;
  Token? explicit = input()!;
}
