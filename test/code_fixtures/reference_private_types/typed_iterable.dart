import 'package:collection/collection.dart';

class TypedIterable extends DelegatingIterable<int> {
  TypedIterable() : super(const [1]);

  @override
  elementAt(index) => super.elementAt(index);

  @override
  get length => super.length;
}
