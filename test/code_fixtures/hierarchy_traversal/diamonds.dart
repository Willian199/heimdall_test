class Token {}

class Root<T> {}

class Shared<T> extends Root<T> {}

typedef SharedAlias<T> = Shared<T>;

class Left<T> extends Shared<T> {}

class Right<T> extends SharedAlias<T> {}

class Join<T> extends Left<T> implements Right<T> {}

class First<T> extends Join<T> {}

class Second<T> extends Join<T> {}

class Subject extends First<Token> implements Second<Token> {
  Subject? read() => null;
}
