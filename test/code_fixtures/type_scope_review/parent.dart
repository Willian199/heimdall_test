import 'first_types.dart' as local;

class Parent<T> {
  Parent(this.values);
  final Map<T, local.Token> values;
}
