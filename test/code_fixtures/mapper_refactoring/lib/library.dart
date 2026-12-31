library mapper_refactoring_fixture;

import 'dependency.dart'
    if (dart.library.io) 'dependency.dart'
    if (dart.library.html) 'missing.dart'
    if (dart.library.js_interop) 'bad%FF.dart';

part 'part.dart';

class Sample {
  const Sample({required this.first, required this.second});

  final int first, second;

  List<int> get props => [first, second];

  Sample copyWith({int? first, int? second}) =>
      Sample(first: first ?? this.first, second: second ?? this.second);

  Dependency? dependency;
}

extension SampleValues on Sample {
  int get total => first + second;
}

extension type Token(int value) {
  int get doubled => value * 2;
}
