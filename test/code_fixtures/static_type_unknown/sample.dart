class Unknown {
  final unavailable = MissingType();
  final cycleA = cycleB;
  final cycleB = cycleA;
}
