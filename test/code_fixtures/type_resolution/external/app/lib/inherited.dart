import 'counter_cubit.dart';
import 'prefixed.dart' show PrefixedBloc;
import 'types.dart';

class FastCounterBloc extends CounterBloc {}

class FastIntCounterBloc extends IntCounterBloc {}

class SpecialCounterCubit extends CounterCubit {
  void increment() => emit(state + 1);
}

class InheritedPrefixedBloc extends PrefixedBloc {}

abstract class InheritedNumbers extends NumberList {}
