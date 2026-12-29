abstract class B {}

class C implements B {}

class CExt extends B {}

mixin M implements B {}

class ViaSuperclass extends C {
  void marker() {}
}

class ViaInterface implements C {
  void marker() {}
}

class ViaInterfaceExt implements CExt {
  void marker() {}
}

class ViaMixin with M {
  void marker() {}
}

class InheritedInterface extends ViaInterface {
  @override
  void marker() {}
}

class InheritedMixin extends ViaMixin {
  @override
  void marker() {}
}

class Unrelated {
  B? value;
  void marker() {}
}

class Root<T> {}

class Middle<T> extends Root<List<T>> {}

class Leaf extends Middle<int> {}

class Pair<A, B> {}

class PairExtends extends Pair<B, C> {
  void marker() {}
}

class HasPair implements Pair<num, String> {}

class RecordChild extends Root<(int, {String label})> {}

class CallbackChild extends Root<int Function(String)> {}

class GenericCallbackChild extends Root<T Function<T>(T)> {}

typedef RecordAlias<T> = (T,);

class RecordMiddle<T> extends Root<RecordAlias<T>> {}

class RecordLeaf extends RecordMiddle<int> {}

typedef Alias<T> = Middle<T>;

class AliasLeaf extends Alias<int> {}

class AppliedAlias = C with M;
typedef MAlias = M;

class UsesAlias with MAlias {}

mixin RootMixin {}
mixin ChildMixin implements RootMixin {}
mixin DeepMixin implements ChildMixin {}

class UsesDeep with DeepMixin {}

class InheritsDeep extends UsesDeep {}

mixin class FlexibleRoot {}

mixin class Flexible implements FlexibleRoot {}

class UsesFlexible with Flexible {}

class ExtendsFlexible extends Flexible {}

class ImplementsFlexible implements Flexible {}

abstract mixin class ValueContract<T> {
  T get value;
}

mixin ValueMixin<T> implements ValueContract<T> {}

class IntValue with ValueMixin<int> {
  @override
  int get value => 1;
  void marker() {}
}

abstract class ValueBase<T> implements ValueContract<T> {}

class IntExtends extends ValueBase<int> {
  @override
  int get value => 1;
  void marker() {}
}

class IntImplements implements ValueMixin<int> {
  @override
  int get value => 1;
  void marker() {}
}

class NumValue with ValueMixin<num> {
  @override
  num get value => 1;
}

class StringValue with ValueMixin<String> {
  @override
  String get value => '';
}

class NestedValue with ValueMixin<List<int>> {
  @override
  List<int> get value => [];
}

base mixin SharedBehavior {}

base mixin class TaggedBehavior {}

final class Combined with SharedBehavior, TaggedBehavior {}

class Base {}

mixin Restricted on Base {}

class ViaRestricted implements Restricted {}

class ValidUse extends Base with Restricted {}

enum MixedEnum with M implements C { value }

extension type Wrapped(int representation) implements Comparable<num> {
  @override
  int compareTo(num other) => representation.compareTo(other);
}

extension NamedExtension on Unrelated {}
