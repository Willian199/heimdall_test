class Subject {
  final int a;
  final int b;
  Subject()
      : a = 0,
        b = bad();
}

int bad() => 1;
