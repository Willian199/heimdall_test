import 'typed.dart' if (dart.library.io) 'alternate.dart' as parent;

class MixedChild extends parent.MixedBase {
  MixedChild(super.input);

  @override
  echo(value) => value;
}
