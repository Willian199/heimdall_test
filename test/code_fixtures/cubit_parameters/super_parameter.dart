import 'types.dart';

class Parent<T> {
  Parent(T value);
}

class Consumer extends Parent<Cubit<int>?> {
  Consumer(super.value);
}
