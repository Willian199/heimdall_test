import 'implementation.dart';

abstract class Product {
  factory Product() = Implementation;
}

abstract class NamedProduct<T> {
  factory NamedProduct.named(T value) = GenericImplementation<T>.named;
}
