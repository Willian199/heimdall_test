class B {}

class Root<T> {}

class Loop<T> extends Loop<List<T>> {}

typedef Alias<T> = Alias<List<T>>;

class AliasSubject extends Alias<int> {}

class Failed extends Loop<int> {}

class Alternative implements Loop<int>, Root<int> {}

class MissingBranch implements Missing, B {}

class MissingOnly implements Missing {}

class SelfCycle extends SelfCycle {}

class Diamond implements Left, Right {}

class Left implements Root<String> {}

class Right implements Root<int> {}

class Intermediate<T> extends Root<T> {}

class RouteA extends Intermediate<String> {}

class RouteB extends Intermediate<int> {}

class Divergent implements RouteA, RouteB {}

class CyclicValues {
  Failed failure;
  Alias<int> alias;
  Alternative alternative;
  Diamond diamond;
  Divergent divergent;
  RecursiveRecord<int> record;
}

typedef RecursiveRecord<T> = (RecursiveRecord<List<T>>,);
typedef RecursiveArgument<T> = Root<RecursiveArgument<List<T>>>;
