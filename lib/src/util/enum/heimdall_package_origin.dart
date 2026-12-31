/// Source origin, independent of whether a file is a validation subject.
///
/// Describes provenance only: selecting an origin does not load sources, grant
/// consultation permission or add a package's files to a project's rule input.
enum HeimdallPackageOrigin {
  /// Sources discovered in the imported tree.
  local,

  /// Sources from the selected Dart SDK.
  dartSdk,

  /// Sources from an installed package.
  external,
}
