class Token {}
class Root<T> {}
class Contract<T> {}
typedef Token Legacy();
mixin CallbackMixin<T> on Root<T Function()> implements Contract<T> {}
