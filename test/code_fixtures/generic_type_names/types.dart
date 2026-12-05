import 'models.dart';
import 'models.dart' as model;

class GenericTypeNames {
  GenericTypeNames(this.nullableField);

  late State<Tipo> genericField;
  late State rawField;
  State<Tipo>? nullableField;
  late State<Outro> otherField;
  late State<List<Tipo?>> nestedField;
  late Pair<Tipo, State<Outro>> multipleField;
  late model.State<Tipo> prefixedField;
  late State<Tipo> Function() callbackField;
  late (State<Tipo>, int) recordField;

  State<Tipo> genericReturn() => State<Tipo>();
  State rawReturn() => State();
  State<Tipo>? nullableReturn() => null;
  State<Outro> otherReturn() => State<Outro>();
  State<List<Tipo?>> nestedReturn() => State<List<Tipo?>>();
  Pair<Tipo, State<Outro>> multipleReturn() => Pair<Tipo, State<Outro>>();
  model.State<Tipo> prefixedReturn() => model.State<Tipo>();
  State<Tipo> Function() callbackReturn() => State<Tipo>.new;
  (State<Tipo>, int) recordReturn() => (State<Tipo>(), 0);

  void genericParameter(State<Tipo> value) {}
  void rawParameter(State value) {}
  void nullableParameter(State<Tipo>? value) {}
  void otherParameter(State<Outro> value) {}
  void nestedParameter(State<List<Tipo?>> value) {}
  void multipleParameter(Pair<Tipo, State<Outro>> value) {}
  void prefixedParameter(model.State<Tipo> value) {}
  void callbackParameter(State<Tipo> Function() value) {}
  void recordParameter((State<Tipo>, int) value) {}
}

class Parent<T> {
  Parent(T? value);
}

class GenericChild extends Parent<State<Tipo>> {
  GenericChild(super.value);
}
