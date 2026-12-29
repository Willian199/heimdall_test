import '../data/widget.dart';
import '../data/widget.dart' as data;

class Literal {
  Type get type => Widget;
}

class MapKey {
  Map<Type, int> get entries => {Widget: 1};
}

class Loop {
  void run(Iterable<dynamic> values) {
    for (final Widget value in values) {
      print(value);
    }
  }
}

class CollectionLoop {
  List<Object> run(Iterable<dynamic> values) => [for (final data.Widget value in values) value];
}

class PatternLoop {
  List<Object> run(Iterable<dynamic> values) => [for (final (Widget value,) in values) value];
}

class Explicit {
  Object build() => new Widget.named();
}

class Constant {
  Object build() => const Widget.named();
}

class Shadow {
  Object read(Object Widget) => Widget;
  List<Object> run(Iterable<Object> values) => [for (final Widget in values) Widget];
}

class Member {
  Object read(dynamic other) => other.Widget;
  void invoke(dynamic other) => other.Widget();
}

class Local {
  Object get Widget => 1;
  Object read() => Widget;
}

class Inherited extends Local {
  Object readAgain() => Widget;
}

class Qualified {
  Object build() => new data.Widget.named();
}

class Example {
  Type get type => Widget;

  Object create() => new Widget.named(1);

  void process(Iterable<dynamic> values) {
    for (final Widget value in values) {
      print(value);
    }
  }
}
