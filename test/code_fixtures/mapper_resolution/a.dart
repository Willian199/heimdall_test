class Service {}

class Stamp {}

class Base {}

typedef Identity<T> = T;

class Origin {
  Origin();
  Origin.named();
  Origin._private();
  factory Origin.factoryOnly() => Origin();
}
