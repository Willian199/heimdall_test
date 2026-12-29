import 'package:bloc/bloc.dart' show Cubit;

class CustomCubit extends Cubit<int> {
  CustomCubit() : super(0);

  void directMarker() {}
}

class InterfaceCubit extends UnrelatedCubit implements CustomCubit {
  void interfaceMarker() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

mixin CubitMixin implements CustomCubit {}

class MixedCubit extends UnrelatedCubit with CubitMixin {
  void mixinMarker() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class UnrelatedCubit {
  void unrelatedMarker() {}
}
