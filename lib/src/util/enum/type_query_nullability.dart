/// Nullability required at one node of a DSL type query.
enum TypeQueryNullability {
  /// An unmarked name accepts nullable and non-nullable types.
  any,

  /// A `?` suffix requires a type that admits null.
  nullable,

  /// A `!` suffix requires a type that excludes null.
  nonNullable,
}
