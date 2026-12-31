import 'types.dart' as p;

class Generic<T> {
  p.T? field;
}

class MethodGeneric {
  p.T echo<T>(p.T value) => value;
}
