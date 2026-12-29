abstract class Parent<T> {}

abstract class Middle<T> extends Parent<List<T>> {}

abstract class VersionRoot {}

abstract class VersionType implements VersionRoot {}

abstract class FirstVersion {}

abstract class Versioned extends FirstVersion {}

abstract mixin class PackageContract<T> {
  T get value;
}

mixin PackageMixin<T> implements PackageContract<T> {}
mixin PackageRoot {}
mixin PackageChild implements PackageRoot {}
