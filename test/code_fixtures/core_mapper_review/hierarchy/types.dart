class Base<T> {}

typedef Parent<T> = Base<T>;

mixin Tagged {}

abstract interface class Contract {}

// The duplicate name is intentional. Each parsed declaration has its own parents.
class Duplicate extends Parent<String> with Tagged implements Contract {
  void first() {}
}

class Duplicate {
  void second() {}
}
