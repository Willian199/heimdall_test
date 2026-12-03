/// Which dependency targets a layer rule considers.
enum LayerDependencyScope {
  /// Only imported targets assigned to conventional layers.
  declaredLayers,

  /// All imported targets, including targets outside declared layers.
  importedFiles,

  /// Imported targets and import-path fallbacks inside the imported root.
  projectFiles,
}
