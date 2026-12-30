import 'package:type_reference/origins.dart' as ref;

class Stamp {
  const Stamp();

  static Stamp create() => const Stamp();
}

typedef ExternalStamp = ref.Stamp;

@ref.Stamp()
class Stamped {
  final ref.Stamp remoteStamp = const ref.Stamp();
  final localStamp = const Stamp();
  final ExternalStamp aliasStamp = const ExternalStamp();

  @ref.marker
  ref.Stamp copyStamp(ref.Stamp value) => ref.Stamp.create();

  Stamp localCopy(Stamp value) => Stamp.create();

  ref.Stamp makeStamp() => ref.Stamp();
  ref.Stamp? optionalStamp(ref.Stamp? value) => value;
  ref.Stamp namedStamp() => const ref.Stamp.named();
  Stamp makeLocalStamp() => const Stamp();
}

extension StampExtension on ref.Stamp {
  void stampMarker() {}
}
