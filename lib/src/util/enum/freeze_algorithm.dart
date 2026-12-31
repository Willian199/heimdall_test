/// Defines when a current finding matches a baseline occurrence.
///
/// Every mode compares the imported scan root, scan-relative path and diagnostic
/// ID (or message when no ID is supplied). Matching consumes occurrence counts.
enum FreezeAlgorithm {
  /// File, diagnostic, line and column must match.
  exactLocation,

  /// File and diagnostic must match, regardless of source position.
  ignoreLocation,

  /// Compares the trimmed source line in addition to path and diagnostic.
  sourceLine,

  /// Compares relevant syntax tokens; declaration bodies are excluded.
  ///
  /// The wrapper's whitespace and comment options control token normalization.
  tokens,

  /// Compares owning symbols and relevant expression or target identities.
  ///
  /// A changed declaration body does not change its owning symbol. Expression
  /// findings still include their target, so different calls remain distinct.
  structural,
}
