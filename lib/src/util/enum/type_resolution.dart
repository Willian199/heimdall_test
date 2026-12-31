/// Assignability rules default to [hierarchy], including name patterns.
/// Other rules default to [textual] for prefixes, suffixes and regular
/// expressions, and [direct] for exact names.
/// For either resolved mode, `fromPackage` limits the matched declaration's
/// origin without granting access to any additional sources.
enum TypeResolution {
  /// Match only the resolved declaration itself. A relationship rule starts
  /// at the declared superclass, interface or mixin.
  direct,

  /// Expand aliases and follow superclasses, interfaces and mixins. Relationship rules
  /// still require their specified initial clause.
  hierarchy,

  /// Compare the written spelling without lookup, alias
  /// expansion, mixin inference or traversal. Cannot be used with `fromPackage`.
  textual;

  /// Rejects constraints that require looking up a declaration in textual mode.
  void checkPackage(String? fromPackage) {
    if (this == textual && fromPackage != null) {
      throw ArgumentError.value(fromPackage, 'fromPackage', 'Textual matching cannot determine a declaring package.');
    }
  }
}
