import 'dependency.dart' as dep;

class Token {}
class ScopedMixin extends dep.Root<dep.Legacy> with dep.CallbackMixin {}
class ScopedNullable extends dep.Root<dep.Token?> {}
