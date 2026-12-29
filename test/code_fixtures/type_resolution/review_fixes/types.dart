class Marker {}

class Other {}

class Root<T> {}

class Contract<T> {}

class Box<T> {}

class Generic<T extends Marker> extends Root<T> {}

Root<T> genericParent<T extends Marker>(Generic<T> value) => value;

mixin Inferred<T> on Root<T> implements Contract<T> {}

class InferredUse extends Root<Marker> with Inferred {}

class GenericUse<T> extends Root<T> with Inferred {}

class NamedUse = Root<Marker> with Inferred;

mixin First<T> on Root<T> {}

mixin Second<T> on First<T> implements Contract<Box<T>> {}

class MultipleUse extends Root<Marker> with First, Second {}

mixin RecordInferred<T> on Root<(T,)> implements Contract<T> {}

class RecordUse extends Root<(Marker,)> with RecordInferred {}

typedef Marker Legacy(Marker value);
typedef Modern = Marker Function(Marker);
typedef T LegacyGeneric<T>(T value);
typedef ModernGeneric<T> = T Function(T);

class LegacyOwner extends Root<Legacy> {}

class ModernOwner extends Root<Modern> {}

class LegacyGenericOwner extends Root<LegacyGeneric<Marker>> {}

class ModernGenericOwner extends Root<ModernGeneric<Marker>> {}

typedef Marker LegacyHigherOrder(Marker callback(Marker argument));
typedef ModernHigherOrder = Marker Function(Marker Function(Marker));
typedef Marker LegacyNamed({required Marker value, Other? optional});
typedef ModernNamed = Marker Function({required Marker value, Other? optional});

class HigherOrderOwner extends Root<LegacyHigherOrder> {}

class NamedCallbackOwner extends Root<LegacyNamed> {}

class GenericLeaf extends Generic<Marker> {}

class GenericMixinLeaf extends GenericUse<Marker> {}

mixin ForwardDefault<T extends U, U extends Marker> implements Contract<T> {}

class DefaultUse with ForwardDefault {}

mixin PartialDefault<T extends U, U> on Root<U> implements Contract<T> {}

class PartialUse extends Root<Marker> with PartialDefault {}
