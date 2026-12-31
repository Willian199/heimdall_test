import 'dart:io' as left;
import 'dart:io' as right;

class Primary {
  Primary();

  int visible = 1, _hidden = 2;

  int get value => visible;

  set value(int newValue) => visible = newValue;

  int operator +(int other) => _hidden + other;
}

class _Secondary {
  void run() {}

  _Secondary();
}
