/// Local types keep the assignability checks independent of SDK lookup.
class A {}

class TypeNames {
  TypeNames(this.nullableField);

  String? nullableField;
  String requiredField = '';
  var inferredField = '';
  late List<String?>? nestedField;
  late (String?, int)? recordField;
  void Function()? callbackField;
  A? nullableA;
  A requiredA = A();

  String? nullableReturn() => null;
  String requiredReturn() => '';
  inferredReturn() => '';
  List<String?>? nestedReturn() => null;
  (String?, int)? recordReturn() => null;
  void Function()? callbackReturn() => null;

  void nullableParameter(String? value) {}
  void requiredParameter(String value) {}
  void untypedParameter(value) {}
  void nestedParameter(List<String?>? value) {}
  void recordParameter((String?, int)? value) {}
  void callbackParameter(void Function()? value) {}
  void nullableAParameter(A? value) {}
  void requiredAParameter(A value) {}
}

class Parent<T> {
  Parent(T? value);
}

class Child extends Parent<String> {
  Child(super.value);
}
