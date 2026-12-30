abstract class Seal {}

class Stamp implements Seal {
  const Stamp();
  const Stamp.named();

  static Stamp create() => const Stamp();
}

const marker = Stamp();
