abstract class Box<A, B> {
  A operator [](int index);
  A get payload;
}

abstract class Reversed<X, Y> extends Box<Y, X> {}
