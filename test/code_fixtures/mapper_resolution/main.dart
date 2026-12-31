import 'dart:async';

import 'a.dart' if (dart.library.io) 'b.dart' show Service;
import 'a.dart' hide Service, Stamp;
import 'a.dart' as p;
import 'a.dart' if (dart.library.io) 'package:type_reference/origins.dart' as ref show Stamp;

part 'piece.dart';

class Consumer {
  late Service service;
  late ref.Stamp stamp;
  late p.Base qualified;
}

class Mid extends Base {}

class Leaf extends Mid {}

class Other {}

class Aliases {
  late Identity<Other> first;
  late Identity<Leaf> second;
}

class Box<T> {}

mixin M {}

class Mixed = Origin with M;

class Factory {
  static final callback = () => 1;
  static int Function() get getter => callback;
  static int create() => 1;
}

class Calls {
  Leaf leaf() => Leaf();
  FutureOr<Leaf> future() => Leaf();
  Object mixed() => Mixed();
  Object named() => Mixed.named();
  Object invalid() => [Mixed._private(), Mixed.factoryOnly()];
  Object stored() {
    final make = Box<Leaf>.new;
    return make();
  }

  int callbacks() => (Factory.callback)() + (Factory.getter)() + (Factory.create)();
}

class Root<T> {}

class Shared<T> extends Root<T> {}

class Left<T> extends Shared<Box<T>> {}

class Right<T> extends Shared<Box<T>> {}

class Join<T> extends Left<T> implements Right<T> {}

class Subject extends Join<Leaf> {}
