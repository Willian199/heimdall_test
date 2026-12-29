class Base {
  void inheritedMethod() {}
}

class FirstInterface {}

class SecondInterface {}

mixin FirstMixin {
  int get inheritedGetter => 0;
}

mixin LastMixin {}

class Child extends Base
    with FirstMixin, LastMixin
    implements FirstInterface, SecondInterface {
  Child();
  Child.named();

  int first = 0, second = 0;
  int _private = 0;
  static int staticField = 0;

  int get value => first;
  set value(int next) => first = next;
  int get getterOnly => second;
  set setterOnly(int next) => second = next;
  void method() {}
  static void staticMethod() {}
  Child operator +(Child other) => this;
}

class Applied = Base
    with FirstMixin, LastMixin
    implements FirstInterface, SecondInterface;

mixin Constrained on Base, Child implements FirstInterface, SecondInterface {
  void mixinMethod() {}
}

enum Choice
    with FirstMixin, LastMixin
    implements FirstInterface, SecondInterface {
  one;

  void enumMethod() {}
}

extension Values on Child {
  int get extensionValue => first;
  static int staticValue = 0;
}

extension type Wrapper(int representation)
    implements FirstInterface, SecondInterface {
  int get wrappedValue => representation;
}

class Empty {}

void topLevelFunction() {}

int topLevelVariable = 0;

typedef Alias = Child;
