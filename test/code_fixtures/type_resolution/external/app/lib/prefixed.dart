import 'dart:core' as core;
import 'package:type_reference/api.dart' as ref;

abstract class CounterEvent {}

abstract class PrefixedBloc extends ref.Bloc<CounterEvent, core.int> {
  PrefixedBloc() : super(0);
}

abstract class Bloc {}

abstract class Homonym extends ref.Bloc<CounterEvent, core.int> {
  Homonym() : super(0);
}
