import 'types.dart';

typedef Handler = void Function(Cubit<int> value);

class SignaturesOnly {
  late void Function(Cubit<int>) callback;
  void Function(Cubit<int>) returned() => throw 0;
  void register(void Function(Cubit<int>) listener) {}
  void legacy(void listener(Cubit<int> value)) {}
}
