class Unknown {
  final unknown = missing()!;
}

class Contract<T> {}

extension Helper on Token {}

class InvalidExtension implements Helper {}

class Token {}

class Constraint<T> {}

mixin ByConstraint<T> on Constraint<T> implements Contract<T> {}

class Subject extends Constraint<Token> with ByConstraint {}

class BadBranch implements Contract<Missing> {}

class Spinning<T> extends Spinning<List<T>> {}

class Survivor implements Spinning<int>, Contract<Token> {}

extension FindContract<T> on Contract<T> {}

typedef AliasCycle<T> = AliasCycle<List<T>>;

class AsyncCycle<T> implements Future<AsyncCycle<List<T>>> {}

typedef F = Future<Token>;

class Wrapper<T> implements Future<T> {}

typedef W<T> = Wrapper<T>;
