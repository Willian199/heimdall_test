class Marker {}
class Child extends Marker {}
class Other {}
class Root<T> {}
class Pair<A, B> {}
class Contract<T> {}

typedef MaybeMarker = Marker?;
typedef Identity<T> = T;
typedef Wrapped<T> = Root<T>;
typedef NullableRoot = Root<Marker?>?;

class ExtendsPlain extends Root<Marker> { void marker() {} }
class ExtendsNullable extends Root<Marker?> { void marker() {} }
class ImplementsPlain implements Root<Marker> { void marker() {} }
class ImplementsNullable implements Root<Marker?> { void marker() {} }
mixin M<T> implements Root<T> {}
class MixesPlain with M<Marker> { void marker() {} }
class MixesNullable with M<Marker?> { void marker() {} }
class Middle<T> extends Root<T> {}
class IndirectNullable extends Middle<Marker?> {}
class AliasArgument extends Root<MaybeMarker> {}
class Generic<T> extends Root<T> {}
class Bounded<T extends Marker> extends Root<T> {}
class Nested extends Root<Root<Marker?>> {}
class Multiple implements Pair<Marker?, Other> {}
class CallbackOwner extends Root<Marker Function(Marker?)> {}
class RecordOwner extends Root<(Marker?, Other)> {}
class NoClause {}

class Fields {
  late Marker plain;
  Marker? nullable;
  late Child child;
  Child? nullableChild;
  MaybeMarker alias;
  late Root<Marker> rootPlain;
  late Root<Marker?> rootNullable;
  NullableRoot aliasRoot;
  late Marker Function(Marker?) callback;
  late (Marker?, Other) record;
  void receivePlain(Marker value) {}
  void receiveNullable(Marker? value) {}
}

typedef Marker Legacy();
typedef T GenericLegacy<T>();
typedef WrappedLegacy<T> = GenericLegacy<T>;
mixin CallbackMixin<T> on Root<T Function()> implements Contract<T> {}
class LegacyMixinUse extends Root<Legacy> with CallbackMixin {}
class GenericLegacyMixinUse extends Root<GenericLegacy<Marker>> with CallbackMixin {}
class WrappedLegacyMixinUse extends Root<WrappedLegacy<Marker>> with CallbackMixin {}
