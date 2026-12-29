class Empty {}

class ConstructorOnly {
  ConstructorOnly();
}

class StaticOnly {
  StaticOnly._();

  static const int value = 1;

  static int get total => value;

  static void invoke() {}
}

class Mixed {
  Mixed();

  static const int value = 1;

  int first = 0;
  int second = 0;

  int get total => first + second;

  void invoke() {}
}
