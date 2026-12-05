import 'parent.dart';
import 'second_types.dart' as local;
import 'first_types.dart' as first;

class Child extends Parent<local.Token> {
  Child(super.values);
}

// Both namespaces must be available to query the child's parameter types.
first.Token firstToken() => first.Token();

class Cubit {}

class Methods {
  void nullable<T extends Cubit>(T? value) {}
  void nested<T extends Cubit>(List<T?> value) {}
}
