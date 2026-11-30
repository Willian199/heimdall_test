import 'definitions.dart';
import 'definitions.dart' as source;
part 'import_part.dart';

int VariableToken = 0, SecondVariableToken = 0;
void FunctionToken() {}
int get GetterToken => 0;
set SetterToken(int value) {}
void Never() {}
void DateTime() {}

class OwnType {}

class _PrivateType {}

Object makeSetterToken() => source.SetterToken<int>();
