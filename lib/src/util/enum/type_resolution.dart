/// Controls how rules match an explicitly written extends, implements or with
/// clause. Exact rules default to [direct], name patterns to [hierarchy].
/// For either resolved mode, `fromPackage` limits the matched declaration's
/// origin without granting access to any additional sources.
enum TypeResolution {
  /// Match only the type named in the required clause (expanding aliases).
  direct,

  /// Also follow the initial type's superclass, interfaces and mixins.
  /// The subject must still declare the required initial relationship.
  hierarchy,

  /// Compare only the spelling on the initial clause, without lookup, alias
  /// expansion, mixin inference or traversal. Cannot be used with `fromPackage`.
  textual,
}
