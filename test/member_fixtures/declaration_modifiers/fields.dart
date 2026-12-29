class FieldModifiers {
  FieldModifiers();

  int mutable = 0;
  var inferred = 0;
  final int finalValue = 1;
  static const int constant = 2;
  late int deferred;
  late int initializedLate = 1;
  late final int once;
  late final int initializedOnce = 1;
  late final int first, second = 2;
  static late int shared;
  String? nullable;

  void method() {}
  int get accessor => mutable;
}
