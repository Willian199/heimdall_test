class Box<T> {
  const Box(this.value);

  final T value;

  R map<R>(R Function(T) convert) => convert(value);
}

class Values {
  final number = Box(1).map((value) => value);
  final text = Box('text').map((value) => value);
  final nested = Box(1).map((outer) => Box('text').map((inner) => outer));
}
