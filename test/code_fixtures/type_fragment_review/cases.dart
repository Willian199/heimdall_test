typedef Labelled<T> = ({int T, T value});
typedef Callback<T> = T Function<T>(T);
typedef CallbackRecord<T> = ({T outer, U Function<U>(U) callback});
typedef Singleton<T> = (T,);
typedef Wrapped<T> = List<Singleton<T>>;

class Shapes {
  late Labelled<String> labelled;
  late Labelled<String>? nullableLabelled;
  late Callback<int> callback;
  late CallbackRecord<int> callbackRecord;
  late Wrapped<int> records;
  late List<(int,)> directRecords;
  late (int,) Function((int,)) recordCallback;
  late T Function<T>(U Function<U>(T, U)) nestedCallback;

  int sum(int first, int second) => first + second;
  String text() => 'a; b';
  String raw() => r'a /* b */ ; c';
  String interpolate(int n) => 'sum = ${n + 1}';
  int increment(int n) => n++;
}

T identity<T>(T value) => value;
