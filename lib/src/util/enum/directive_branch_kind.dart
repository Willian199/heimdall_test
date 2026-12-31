/// Result classification for one written directive branch.
enum DirectiveBranchKind {
  /// A lexical local path identifies a file in the imported snapshot.
  importedLocal,

  /// A lexical local path has no corresponding imported source.
  outsideSnapshot,

  /// A supported SDK or other-package URI requires separate consultation.
  external,

  /// The written URI is absent, malformed or unsupported.
  invalid,

  /// A named part-of declaration describes library ownership, not a URI.
  namedPartOf,
}
