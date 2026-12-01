/// How a layer constraint interprets its named layers.
enum LayerConstraintMode {
  /// Rejects every layer outside the configured list.
  allowOnly,

  /// Rejects only the layers in the configured list.
  deny,
}
