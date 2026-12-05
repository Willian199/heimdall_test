import 'dart:async';

typedef NullableNumber = int?;

class FutureCases {
  late Future<int>? future;
  late int? value;
  late FutureOr<int> union;
}

FutureOr<int>? nullableUnion(Future<int>? value) => value;
FutureOr<int?> nullableValueUnion(Future<int>? value) => value;
FutureOr<int>? nullableScalar(int? value) => value;
