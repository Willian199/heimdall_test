class Base<T> {
  Base(dynamic input);
  Base.named({required dynamic input});

  int typed(int value) => value;
  T echo(T value) => value;
}

typedef Alias<T> = Base<T>;

class MixedBase {
  MixedBase(dynamic input);

  dynamic echo(dynamic value) => value;
}
