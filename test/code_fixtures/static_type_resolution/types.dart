class State {}

class OtherState {}

class Cubit<T> {}

class ProductCubit extends Cubit<State> {}

class Box<T> {
  Box(this.value);
  final T value;
}

class Mark<T> {
  const Mark();
  const Mark.named();
}

const mark = Mark<int>();
const forwardedMark = mark;

class Marks {
  static const value = Mark<String>();
}

ProductCubit createCubit() => ProductCubit();
T identity<T>(T value) => value;

abstract class Contract<T> {
  T load();
  void accept(T value);
}
