class Tipo {}

class Outro {}

class State<T> {}

class intvalue {}

class Shapes {
  late State<Map<String, Tipo?>>? spacedField;
  State<Map<String, Tipo?>>? spacedReturn() => null;
  void spacedParameter(State<Map<String, Tipo?>>? value) {}

  late State<void Function(Tipo?)>? callbackField;
  State<void Function(Tipo?)>? callbackReturn() => null;
  void callbackParameter(State<void Function(Tipo?)>? value) {}

  late State<(void Function(Tipo?),)>? wrappedField;
  State<(void Function(Tipo?),)>? wrappedReturn() => null;
  void wrappedParameter(State<(void Function(Tipo?),)>? value) {}

  late State<({int value})> recordField;
}
