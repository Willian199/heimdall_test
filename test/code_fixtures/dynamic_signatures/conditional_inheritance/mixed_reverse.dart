import 'alternate.dart' if (dart.library.io) 'typed.dart' as parent;

class ReversedMixedChild extends parent.MixedBase {
  ReversedMixedChild(super.input);

  @override
  echo(value) => value;
}
