import 'dependency.dart' as dep;

class Token {}

class ScopedMixin extends dep.Root<dep.Token> with dep.Inferred {}

class ScopedAlias extends dep.Root<dep.Legacy> {}
