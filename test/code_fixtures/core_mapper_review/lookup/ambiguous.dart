import 'api.dart' as api;
import 'other.dart' as api;

class AmbiguousConsumer {
  api.Alias ambiguousResult() => throw UnimplementedError();
}
