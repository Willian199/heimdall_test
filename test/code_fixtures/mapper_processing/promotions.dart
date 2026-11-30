class Target {}

void conditionWrite(Object value, Object other) {
  if (value is Target && ((value = other) != null)) {
    value.toString();
  }
}

void conditionWriteBeforeGuard(Object value, Object other) {
  if (((value = other) != null) && value is Target) {
    value.toString();
  }
}

void closureShadow(Object value) {
  if (value is Target) {
    void unused() {
      var value = 1;
      value++;
    }

    value.toString();
  }
}

void blockShadow(Object value) {
  if (value is Target) {
    {
      var value = 1;
      value++;
    }
    value.toString();
  }
}

void sameBindingWrite(Object value, Object other) {
  if (value is Target) {
    value = other;
    value.toString();
  }
}

void capturedWrite(Object value, Object other) {
  if (value is Target) {
    void change() {
      value = other;
    }

    change();
    value.toString();
  }
}

void unchanged(Object value) {
  if (value is Target) {
    value.toString();
  }
}
