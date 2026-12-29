import 'barrel.dart' as first;
import 'second.dart' as second;

class Scoped extends first.Middle<second.Token> {}

class Root<T> {}

class Homonym extends first.Root<int> {}
