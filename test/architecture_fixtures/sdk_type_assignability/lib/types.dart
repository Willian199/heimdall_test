import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';

class SdkFields {
  late Stream rawStream;
  late SplayTreeMap rawTree;
  late ListBase<int> listBase;
  late StreamController<int> controller;
  late Float32x4List vectors;
  late Uint8List bytes;
  late String text;
  late Future<int> future;
  late FutureOr<int> futureOr;
  late Iterable<String> strings;
  late IntegerList customList;
  late AliasList aliasList;
  late Bounded bounded;
  late ForwardBound forwardBound;
  late RecursiveBound recursiveBound;

  void consume(ListBase<int> values) {}
}

abstract class IntegerList extends ListBase<int> {}

abstract class AliasList = Object with ListMixin<int>;

class Bounded<T extends num> {}

class ForwardBound<T extends U, U extends num> {}

class RecursiveBound<T extends Comparable<T>> {}

extension NumberItems<E extends num> on Iterable<E> {
  E get firstNumber => first;
}

extension StringItems<E extends String> on Iterable<E> {
  E get firstString => first;
}

// Compiler controls: these assignments must remain valid Dart.
Stream<dynamic> rawStreamControl(Stream value) => value;
Map<dynamic, dynamic> rawTreeControl(SplayTreeMap value) => value;
Iterable<num> listControl(ListBase<int> value) => value;
StreamSink<num> controllerControl(StreamController<int> value) => value;
List<Float32x4> vectorControl(Float32x4List value) => value;
Comparable<String> stringControl(String value) => value;
Iterable<num> customListControl(IntegerList value) => value;
Iterable<num> aliasListControl(AliasList value) => value;
num extensionControl(Uint8List value) => value.firstNumber;
