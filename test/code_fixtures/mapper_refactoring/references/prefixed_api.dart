import 'implementation.dart' as impl;

abstract class PrefixedProduct<T> {
  factory PrefixedProduct(T value) = impl.PrefixedImplementation<T>;
}
