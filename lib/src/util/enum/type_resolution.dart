/// Controls navigation after a declaration's explicitly written relationship.
enum TypeResolution {
  /// Match only the type named in the required clause (expanding aliases).
  direct,

  /// Also follow the initial type's superclass, interfaces and mixins.
  /// The subject must still declare the required initial relationship.
  hierarchy,
}
