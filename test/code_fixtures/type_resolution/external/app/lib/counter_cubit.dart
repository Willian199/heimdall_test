import 'package:bloc/bloc.dart';

class CounterCubit extends Cubit<int> {
  CounterCubit() : super(0);
}

class SameFileCubit extends CounterCubit {}

class IntCounterBloc extends Bloc<int, int> {
  IntCounterBloc() : super(0);
}
