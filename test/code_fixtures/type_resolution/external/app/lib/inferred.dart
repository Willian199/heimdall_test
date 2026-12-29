import 'package:type_reference/inferred.dart' as ref;

class Token {}

class ExternalInferred extends ref.Root<ref.Token> with ref.Inferred {}

class ExternalLegacy extends ref.Root<ref.Legacy> {}

class ExternalLegacyMixin extends ref.Root<ref.Legacy> with ref.CallbackMixin {}
