import 'parent.dart' as parent;

T identity<T>(T value) => value;
T? defaults<T extends U, U extends num>() => null;
T first<T>(Iterable<T> values) => values.first;
T mapped<K, T>(Map<K, T> values) => values.values.first;
int Function() get thunk =>
    () => 2;

class Operations {
  static int Function() get action =>
      () => 3;
  int Function() get getter =>
      () => 4;
  final int Function() callback = () => 5;
  T call<T>(T value) => value;
}

class GenericBase {
  T change<T>(T value) => value;
}

class GenericChild extends GenericBase {
  @override
  change<U>(U value) => value;
}

class CrossChild extends parent.Parent {
  @override
  wrap<U>(U value) => super.wrap<U>(value);
}

class ImplicitChild extends parent.Parent {
  @override
  wrap<U>(value) => super.wrap<U>(value);
}

class Fields {
  static const value = 'outer';
  static const error = 7;
  final viaGetter = thunk();
  final viaStaticGetter = Operations.action();
  final viaMemberGetter = Operations().getter();
  final viaMemberField = Operations().callback();
  final genericVariable = (() {
    final function = identity;
    return function('hello');
  })();
  final explicitGeneric = (<T>(T value) => value)<String>('hello');
  final inferredGeneric = (<T>(T value) => value)(2);
  final callable = Operations()(1);
  final namedCall = Operations().call('hello');
  final functionCall = ((int value) => value).call(1);
  final inheritedGeneric = GenericChild().change('hello');
  final loop = (() {
    for (final value in [1]) {
      return value;
    }
    return 0;
  })();
  final normalLoop = (() {
    for (var index = 0; index < 1; index++) {
      return index;
    }
    return 0;
  })();
  final shadowedLoop = (() {
    final value = 'local';
    for (final value in [1]) {
      return value;
    }
    return value.length;
  })();
  final typedCatch = (() {
    try {
      throw StateError('fixture');
    } on StateError catch (error) {
      return error;
    }
  })();
  final mixed = [1, 'text'];
  final commonIterable = true ? <int>[1] : <String>{'text'};
  final sameGeneric = true ? <int>[1] : <String>['text'];
  final crossScope = CrossChild().wrap('hello').value;
  final crossTearOff = (() {
    final function = CrossChild().wrap;
    return function('hello').value;
  })();
  final forwardDefaults = defaults();
  final defaultTearOff = (() {
    final function = defaults;
    return function();
  })();
  final implicitParameter = ImplicitChild().wrap('hello').value;
  final iterableArgument = first([1]);
  final mapArgument = mapped({'value': 'hello'});
  final collectionLoop = [
    for (final value in [1]) value,
  ];
  final stackTrace = (() {
    try {
      throw StateError('fixture');
    } catch (error, stack) {
      return stack;
    }
  })();
}

Object compilerCommon() => Fields().commonIterable;
List<Object> compilerGeneric() => Fields().sameGeneric;
num? compilerDefaults() => Fields().forwardDefaults;
String compilerImplicitParameter() => Fields().implicitParameter;
