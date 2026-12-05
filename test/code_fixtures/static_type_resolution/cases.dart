import 'types.dart';
import 'types.dart' as types;

@types.Mark<int>()
class PrefixedAnnotation {}

@types.Mark<int>.named()
class NamedAnnotation {}

@types.forwardedMark
class ConstantAnnotation {}

@Marks.value
class StaticConstantAnnotation {}

class Fields {
  Fields(this.formal);
  final formal;
  final inferredCubit = ProductCubit(), count = 1;
  final _hidden = 'private', visible = true;
  Object broad = ProductCubit();
  dynamic dynamicValue = ProductCubit();
  var implicitDynamic;
  final fromCall = createCubit();
  final fromGenericCall = identity(ProductCubit());
  final box = Box(ProductCubit());
  final list = [ProductCubit()];
  final map = {'key': ProductCubit()};
  final nullable = true ? ProductCubit() : null;
  final record = (ProductCubit(), label: 'value');
  final callback = (int value) => ProductCubit();
  final callbackResult = ((int value) => ProductCubit())(1);
  final optionalCallback = ([int value = 0]) => ProductCubit();
  final namedCallback = ({required int value}) => ProductCubit();
  final recordValue = (ProductCubit(), label: 'value').$1;
  final first = [ProductCubit()].first;
  final future = Future.value(ProductCubit());
  @types.mark
  final annotated = ProductCubit();
  @types.Mark<int>()
  void annotatedMethod() {}
  omittedReturn() => 1;
  void receive(value) {}
  Future<ProductCubit> explicitAsync() async => ProductCubit();
}

class Inherited extends Contract<ProductCubit> {
  @override
  load() => ProductCubit();
  @override
  void accept(value) {}
}

void topLevel(value) {}
