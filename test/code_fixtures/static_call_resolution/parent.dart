class Box<T> {
  Box(this.value);
  final T value;
}

class Parent {
  Box<T> wrap<T>(T value) => Box(value);
}
