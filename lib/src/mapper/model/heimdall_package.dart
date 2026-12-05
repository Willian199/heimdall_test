/// Package identity associated with an imported source file.
///
/// A recursive scan may contain several packages. Each file retains its own
/// package root for URI resolution and consultation of external libraries.
final class HeimdallPackage {
  /// Creates immutable metadata for an absolute, normalized package [rootPath].
  const HeimdallPackage({required this.rootPath, required this.name});

  /// Absolute directory containing the package's `pubspec.yaml`.
  final String rootPath;

  /// Package name, or null for source trees without package metadata.
  final String? name;
}
