import 'package:bloc/bloc.dart' hide BlocBase;

class HiddenBloc extends Bloc<int, int> {
  HiddenBloc() : super(0);
}
