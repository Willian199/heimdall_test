import 'typed.dart' if (dart.library.io) 'alternate.dart' as parent;

class Child extends parent.Base<int> {
  Child(super.input);

  @override
  typed(value) => value;

  @override
  echo(value) => value;
}

class NamedChild extends parent.Base<int> {
  NamedChild({required super.input}) : super.named();
}

class AliasedChild extends parent.Alias<int> {
  AliasedChild(super.input);

  @override
  echo(value) => value;
}
