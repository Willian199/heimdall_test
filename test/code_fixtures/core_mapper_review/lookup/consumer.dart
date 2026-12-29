import 'api.dart' as api;

class Product {
  Product.build();
}

class Consumer {
  void useStatic() => api.Product.build();

  void useLocal() {
    void invoke() => api.Product.build();
    invoke();
  }

  void shadowPrefix(dynamic api) => api.Product.build();

  void useConstructor() => api.Alias.named();
}
