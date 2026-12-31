/// Lexical validation shared by source policies and directive resolution.
extension SourceUriSyntax on Uri {
  static final _packageName = RegExp(r'^[a-z_][a-z0-9_]*$');

  /// Package spelling shared by reference permissions and type origin filters.
  static bool isValidPackageName(String name) => _packageName.hasMatch(name);

  /// Returns safely decoded path segments for a supported Dart source URI.
  /// Relative paths may traverse parents. Package names and paths cannot.
  List<String>? get sourcePathSegments {
    if (hasAuthority || hasQuery || hasFragment) {
      return null;
    }

    if (path.isEmpty || path.startsWith('/')) {
      return null;
    }

    if (hasScheme && scheme != 'package' && scheme != 'dart') {
      return null;
    }

    try {
      final segments = pathSegments;

      if (scheme == 'package' && segments.length < 2) {
        return null;
      }

      for (final segment in segments) {
        if (segment.contains('/') || segment.contains(r'\') || segment.contains('\u0000')) {
          return null;
        }

        if (hasScheme && (segment.isEmpty || segment == '.' || segment == '..')) {
          return null;
        }
      }

      return segments;
    } on FormatException {
      // Uri.tryParse can succeed before percent escapes are decoded as UTF-8.
      return null;
    }
  }
}
