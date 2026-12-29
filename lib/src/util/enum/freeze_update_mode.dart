/// Whether checking a frozen rule may remove resolved baseline entries.
enum FreezeUpdateMode {
  /// Compare without writing. A missing store is always an error.
  readOnly,

  /// Remove resolved occurrences only when analysis coverage is sufficient.
  ///
  /// The root must match and every originally scanned file must be present.
  /// Parse errors anywhere in the project and global ignores suspend pruning.
  pruneResolved,

  /// Remove resolved occurrences assuming the imported snapshot is complete.
  ///
  /// Files absent from the importer, including filtered files, are treated as
  /// removed. The saved scope is replaced with the current imported file set,
  /// even when finding entries are unchanged. No filesystem checks are made.
  /// The scan root must still match; parse errors and global ignores suspend
  /// pruning. New violations are never accepted automatically.
  pruneMissingFiles,
}
