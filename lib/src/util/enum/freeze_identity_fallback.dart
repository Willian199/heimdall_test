/// Behavior when the selected algorithm lacks the necessary source context.
enum FreezeIdentityFallback {
  /// Use file and diagnostic without source position for this finding instead.
  ignoreLocation,

  /// Use file, diagnostic, line and column for this finding instead.
  exactLocation,

  /// Throw rather than silently changing the matching algorithm.
  fail,
}
