import 'dart:async';
import 'types.dart';

class FutureFields {
  FutureOr<Marker?> nullableUnion = null;
  FutureOr<Marker> nonNullableUnion = Marker();
  late FutureOr<Marker>? outerNullableUnion;
  late FutureOr<Never> bottomUnion;
  late FutureOr<Never?> nullableBottomUnion;
  late FutureOr<dynamic> dynamicUnion;
  late FutureOr rawUnion;
}

Future<Never> normalize(FutureOr<Never> value) => value;
