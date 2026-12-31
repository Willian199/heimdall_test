class Root<T> {}

class Direct extends Root<int> {}

typedef Identity<T> = T;
typedef RootAlias<T> = Root<T>;

class Pair<A, B> {}

typedef StringPair<T> = Pair<String, T>;

class IntPair extends Pair<String, int> {}

class WrongPair extends Pair<bool, int> {}

typedef IntRoot = Root<int>;
typedef RecordRoot<T> = Root<(T,)>;
typedef CallbackRoot<T> = Root<T Function(T)>;

class RecordOwner extends Root<(int,)> {}

class CallbackOwner extends Root<int Function(int)> {}

class Values {
  final Identity<Identity<Root<int>>> nested = Direct();
}
