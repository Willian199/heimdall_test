import 'left.dart' as left;
import 'right.dart' as right;

abstract class _LocalSequence<T> implements List<T> {}

abstract class _Parcel<X, Y> {
  X operator [](int index);
  X get payload;
}

abstract class _Projection<X, Y> implements Iterable<Y> {}

late _Projection<dynamic, int> _projected;
late _Projection<int, dynamic> _exposed;
late _Parcel<int, dynamic> _parcel;
late _Parcel<dynamic, int> _otherParcel;
late left.Box<int, dynamic> _left;
late right.Box<int, dynamic> _right;
late left.Reversed<int, dynamic> _reversed;
late left.Reversed<dynamic, int> _concrete;
late _LocalSequence<dynamic> _items;
late _LocalSequence<int> _numbers;
late Map _raw;

final leftIndex = () => _left[0];
final rightIndex = () => _right[0];
final leftPayload = () => _left.payload;
final rightPayload = () => _right.payload;
final reversedIndex = () => _reversed[0];
final concreteIndex = () => _concrete[0];
final reversedPayload = () => _reversed.payload;
final concretePayload = () => _concrete.payload;
final localFirst = () => _items.first;
final localFirstInt = () => _numbers.first;
final localCount = () => _items.length;
final localChain = () => _items.take(1).first;
final localTypedChain = () => _items.cast<int>().first;
final spreadRawKeys = () => {..._raw}.keys.first;
final parcelIndex = () => _parcel[0];
final parcelPayload = () => _otherParcel.payload;
final spreadConcrete = () => [..._projected];
final spreadDynamic = () => [..._exposed];
final loopDynamic = () => [for (final item in _exposed) item];
final loopConcrete = () => [for (final item in _projected) item];

late dynamic _value;
late int? _key;
final conditionalValue = () => {?_key: ?_value};
final conditionalKey = () => {?_key: 1};
final objectMethod = () => _value.toString();
final objectGetter = () => _value.hashCode;
final unknownGetter = () => _value.payload;
