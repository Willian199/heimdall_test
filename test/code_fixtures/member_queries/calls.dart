class Product {
  Product.named();

  static Product build() => Product.named();
}

class Pair {
  final first = Product.build(), second = Product.named();
}
