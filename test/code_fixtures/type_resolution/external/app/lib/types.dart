import 'dart:collection';
import 'package:bloc/bloc.dart';
import 'package:type_reference/api.dart' as ref;

abstract class IterableContract<T> implements Iterable<T> {}

abstract class NumberItems extends IterableContract<int> {}

abstract class NumberList extends ListBase<int> {}

abstract class NumberMixin with ListMixin<int> {}

abstract class CounterEvent {}

abstract class BaseCounterBloc<E> extends Bloc<E, int> {
  BaseCounterBloc() : super(0);
}

class CounterBloc extends BaseCounterBloc<CounterEvent> {}

class VersionCubit extends Cubit<ref.VersionType> {
  VersionCubit(super.initialState);
}

class VersionEventBloc extends BaseCounterBloc<ref.VersionType> {}

typedef IntStateBloc<E> = Bloc<E, int>;

class DirectBloc extends Bloc<CounterEvent, int> {
  DirectBloc() : super(0);
}

abstract class PackageMiddle extends ref.Middle<int> {}

abstract class PackageInterface implements ref.Middle<int> {}

abstract class PrimaryVersion extends ref.Versioned {}

class ExternalMixinValue with ref.PackageMixin<int> {
  @override
  int get value => 1;
}

typedef BehaviorAlias = ref.PackageChild;
class ExternalAppliedAlias = Object with BehaviorAlias;
