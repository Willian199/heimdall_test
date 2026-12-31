import 'custom_cubit.dart';

class DerivedCubit extends MixedCubit {
  void derivedMarker() {}
}

abstract interface class CubitFactory<T> {
  T createInferred();
}

class CubitConsumer implements CubitFactory<MixedCubit> {
  CubitConsumer(this.mixedCubit);

  final customCubit = CustomCubit();
  final interfaceCubit = InterfaceCubit();
  final MixedCubit mixedCubit;
  final unrelatedCubit = UnrelatedCubit();

  DerivedCubit createDerived() => DerivedCubit();
  @override
  createInferred() => MixedCubit();
  dynamic createDynamic() => MixedCubit();
  Never fail() => throw StateError('no result');
  UnrelatedCubit createUnrelated() => UnrelatedCubit();

  void acceptCustom(CustomCubit value) {}
  void acceptInterface(InterfaceCubit value) {}
  void acceptMixin(MixedCubit value) {}
  void acceptBound<T extends CustomCubit>(T value) {}
  void acceptUnrelated(UnrelatedCubit value) {}
}
