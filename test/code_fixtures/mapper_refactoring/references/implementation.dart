import 'api.dart';
import 'prefixed_api.dart';

class Implementation implements Product {}

class GenericImplementation<T> implements NamedProduct<T> {
  GenericImplementation.named(this.value);

  final T value;
}

class PrefixedImplementation<T> implements PrefixedProduct<T> {
  PrefixedImplementation(this.value);

  final T value;
}
