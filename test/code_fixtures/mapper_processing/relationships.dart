class StaticCopy {
  StaticCopy({required this.name});

  final String name;

  static StaticCopy build({required String name}) => StaticCopy(name: 'fixed');

  StaticCopy copyWith({required String name}) => StaticCopy.build(name: name);
}

class DefaultCopy {
  DefaultCopy({required this.name});

  final String name;

  DefaultCopy copyWith({required String name}) => DefaultCopy(name: name);
}

class NamedCopy {
  NamedCopy.named({required this.name});

  final String name;

  NamedCopy copyWith({required String name}) => NamedCopy.named(name: name);
}

class ExplicitNamedCopy {
  ExplicitNamedCopy.named({required this.name});

  final String name;

  ExplicitNamedCopy copyWith({required String name}) => new ExplicitNamedCopy.named(name: name);
}

class FactoryCopy {
  FactoryCopy._({required this.name});

  factory FactoryCopy.named({required String name}) => FactoryCopy._(name: name);

  final String name;

  FactoryCopy copyWith({required String name}) => FactoryCopy.named(name: name);
}

class ShadowedCopy {
  ShadowedCopy({required this.name});

  final String name;

  ShadowedCopy copyWith({required String name, required ShadowedCopy Function({required String name}) ShadowedCopy}) => ShadowedCopy(name: name);
}

class PartialCopy {
  PartialCopy({required this.name});

  final String name;

  PartialCopy copyWith({required String name, required bool replace}) {
    if (replace) {
      return PartialCopy(name: name);
    }
    return PartialCopy(name: 'fixed');
  }
}
