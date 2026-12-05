class Cubit<T> {
  const Cubit();
}

class Parent<T> {
  Parent(this.value);
  final T value;
}

class PositionalChild extends Parent<Cubit<int>?> {
  PositionalChild(String label, super.value);
}

class InferredField {
  InferredField(this.value);
  var value = Cubit<int>();
}

class RecordParent<T> {
  RecordParent(this.value);
  final ({int /* record label */ T, T value}) value;
}

class RecordChild extends RecordParent<Cubit<int>?> {
  RecordChild(super.value);
}

class Box<T> {
  const Box(this.value);
  final T value;
}

class CallbackParent<T> {
  CallbackParent(this.box);
  final Box<({T outer, T Function<T>(T) callback})> box;
}

class CallbackChild extends CallbackParent<Cubit<int>?> {
  CallbackChild(super.box);
}

T identity<T>(T value) => value;

class CastField {
  CastField(this.value);
  var value = (null as Cubit<int>?);
}

class ShadowFactory {
  ShadowFactory(this.value);
  var value = Cubit<int>();
  static String Cubit<T>() => '';
}

class Intermediate<U> extends Parent<List<U?>> {
  Intermediate(super.value);
}

class DeepChild extends Intermediate<Cubit<int>> {
  DeepChild(super.value);
}

class InferredGeneric<T> {
  InferredGeneric(this.value);
  var value = Box<T?>(null);
}

class InferredChild extends InferredGeneric<Cubit<int>> {
  InferredChild(super.value);
}
