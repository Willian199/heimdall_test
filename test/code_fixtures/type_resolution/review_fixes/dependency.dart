class Token {}

class Root<T> {}

class Contract<T> {}

mixin Inferred<T> on Root<T> implements Contract<T> {}

typedef Token Legacy(Token value);
