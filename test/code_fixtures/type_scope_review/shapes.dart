class TupleBox<T> {
  TupleBox();
  TupleBox.named();
}

class Tag<T> {
  const Tag();
}

@Tag<(int,)>()
class Annotated {}

class Shapes {
  late TupleBox<(int,) Function((int,))> field;
  TupleBox<(int,) Function((int,))>? result() => null;
  void parameter(TupleBox<(int,) Function((int,))> value) {}
  void unnamed() {
    TupleBox<(int,)>();
  }

  void named() {
    new TupleBox<(int,)>.named();
  }
}
