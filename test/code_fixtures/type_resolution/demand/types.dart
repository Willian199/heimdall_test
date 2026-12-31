import 'package:bloc/bloc.dart';
import 'package:type_reference/api.dart' as ref;

typedef VersionBase = Cubit<ref.VersionType>;
typedef RecordBase = Cubit<(ref.VersionType, int)>;
typedef CallbackBase = Cubit<void Function(ref.VersionType)>;
typedef AnyInferred<T> = Inferred<T>;

class Unrelated implements ref.VersionType {
  Unrelated.consume();
}

class AliasCubit extends VersionBase {
  AliasCubit(super.initialState);

  static void consume(Object input) {}
}

abstract class RecordCubit implements RecordBase {}

abstract class CallbackCubit implements CallbackBase {}

class Box<T> {
  const Box(this.value);
  final T value;
}

abstract class Contract<T> {}

mixin Inferred<T> on Box<T> implements Contract<T> {}

class Mixed extends Box<ref.VersionType> with Inferred {
  Mixed(super.value);
}

class Signatures {
  final VersionBase state;
  Signatures(this.state);

  VersionBase convert(VersionBase value) => value;
}

class ParameterNames {
  void accept(Box<ref.VersionType> unused, VersionBase value) {}
}

AliasCubit fixed(Object input) => throw UnimplementedError();
AliasCubit independent<T>(T input) => throw UnimplementedError();
T first<T>(T value, Object unused) => value;
T selectFirst<T, U>(T value, U unused) => value;
T bounded<T, U extends Object>(T value, U unused) => value;
R transform<T, R, U>(T value, R Function(T) map, U unused) => map(value);
T Function<T>(T) shadow<T>(T unused) =>
    <T>(T value) => value;
T fromBox<T, U>(Box<(T, U)> value) => value.value.$1;
T fromBound<U, T extends U>(U value) => throw UnimplementedError();

class Calls {
  final fixedResult = fixed(ref.VersionType());
  final independentResult = independent(ref.VersionType());
  final explicitResult = first<AliasCubit>(throw UnimplementedError(), ref.VersionType());
  final inferredResult = first(1, ref.VersionType());
  final selectedResult = selectFirst(1, ref.VersionType());
  final boundedResult = bounded(1, ref.VersionType());
  final mappedResult = transform(1, (value) => value, ref.VersionType());
  final shadowedResult = shadow(ref.VersionType());
  final fromBoxResult = fromBox(const Box<(int, ref.VersionType?)>((1, null)));
  final boundResult = fromBound(1);
  final actualResult = first(ref.VersionType(), 1);

  void invoke() => AliasCubit.consume(ref.VersionType());
  void construct() => Unrelated.consume();
  Change<ref.VersionType?> create() => const Change<ref.VersionType?>(currentState: null, nextState: null);
}

class Dependencies {
  final Cubit<ref.VersionType> state;
  Dependencies(this.state);
}

extension UnrelatedExtension on Box<ref.VersionType> {
  void marker() {}
}

extension AliasExtension on VersionBase {}

@Change<ref.VersionType?>(currentState: null, nextState: null)
class Annotated {}
