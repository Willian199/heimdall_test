import '../cubit_parameters/types.dart';
import '../cubit_parameters/types.dart' as state;

class Plain {
  void accept(Cubit value) {}
}

class Nullable {
  void accept(Cubit? value) {}
}

class Generic {
  void accept(Cubit<int> value) {}
}

class NullableGeneric {
  void accept(Cubit<List<int?>?>? value) {}
}

class FieldFormal {
  FieldFormal(this.value);
  final Cubit<int>? value;
}

class Parent<T> {
  Parent(T value);
}

class SuperFormal extends Parent<Cubit<int>?> {
  SuperFormal(super.value);
}

class LiteralNull {
  void accept(Cubit<Null> value) {}
}

class Prefixed {
  void accept(state.Cubit<int>? value) {}
}

class Safe {
  void accept(NotCubit cubit) {}
  void acceptNull(Null cubit) {}
  Cubit<int>? create() => null;
  final Cubit<int>? field = null;
}
