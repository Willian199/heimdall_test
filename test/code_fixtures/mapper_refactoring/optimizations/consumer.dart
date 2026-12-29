library mapper_optimization_fixture;

export 'symbols.dart';

import 'symbols.dart' if (dart.library.io) 'symbols.dart';

part 'piece.dart';

class Mixed {
  SymbolType? field;
  SymbolAlias? alias;

  int get total => firstValue + secondValue + functionValue() + accessorValue;
}

class ReturnedLists {
  final int always = 1, left = 2, right = 3, shadowed = 4;

  List<int> props(bool condition, Iterable<int> items) => [
    always,
    if (condition) left else right,
    if (condition) (left) else this.left,
    for (final shadowed in items) shadowed,
    for (final item in items) right,
  ];

  List<int> alternate(bool condition) => condition ? [left] : [right];
}
