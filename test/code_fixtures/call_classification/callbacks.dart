// Keep distinct receiver syntax for the field access rules.
// ignore_for_file: unnecessary_this, unnecessary_parenthesis, avoid_single_cascade_in_expression_statements

class Callbacks {
  Callbacks(this.callback);

  final void Function() callback;

  void invoke() => callback();
  void invokeThis() => this.callback();
  void invokeCall() => callback.call();
  void invokeWrapped() => (this).callback();
  void Function() readWrapped() => (this).callback;
  void invokeShadowed(void Function() callback) => callback();
  void invokeExplicit(void Function() callback) => this.callback();
  void invokeOther(Callbacks other) => other.callback();
  void cascadeOther(Callbacks other) {
    other..callback();
  }
}

class Child extends Callbacks {
  Child(super.callback);

  void invokeInherited() => callback();
  void invokeSuper() => super.callback();
}
