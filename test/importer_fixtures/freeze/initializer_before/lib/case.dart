class Subject {
  final int a;
  final int b;
  Subject()
      : a = bad(),
        b = bad();
}

int bad() => 1;
