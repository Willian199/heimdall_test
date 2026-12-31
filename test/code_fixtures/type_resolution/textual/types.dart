class Base<T> {}

class ImplicitReturn extends Base<Function(int)> {}

class ExplicitReturn extends Base<dynamic Function(int)> {}

class PositionalLabel extends Base<int Function(int x)> {}

class NamedRecord extends Base<({String id, int index})> {}

class NamedCallback extends Base<int Function({required String id, required int index})> {}

class Nested extends Base<({int? count, void Function(String? value) callback})> {}

abstract class Interface implements Base<Function(int)> {}

mixin Behavior<T> {}

class Mixed with Behavior<int Function(int x)> {}

class Spaced extends Base</* note */ int Function(int x)> {}
