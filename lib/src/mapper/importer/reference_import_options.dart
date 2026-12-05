import 'dart:convert';

import 'package:path/path.dart' as p;

abstract final class _RegexPatterns {
  static final packageName = RegExp(r'^[a-z_][a-z0-9_]*$');
}

const _defaultSdkLibraries = ['dart:core', 'dart:async', 'dart:collection', 'dart:typed_data'];

/// Allowlist for lazy, query-only library imports.
///
/// These libraries never become validation subjects. The first content query
/// prepares the configured SDK libraries, exact package libraries and Dart files
/// in selected packages together. Dependencies still require explicit permission.
/// Parts are read as part of their owning library.
final class ReferenceImportOptions {
  /// Creates an immutable allowlist. Library entries must be `dart:` or
  /// `package:` URIs; package entries are package names, not paths.
  ///
  /// [sdkLibraries] permits exact SDK library URIs. The default includes
  /// `dart:core`, `dart:async`, `dart:collection` and `dart:typed_data`.
  /// [packageLibraries] permits exact package library URIs, for example
  /// `package:collection/collection.dart`; its default is empty.
  /// [packages] permits every valid library URI within the named packages,
  /// for example `collection`, and defaults to empty.
  /// [sdkPath] optionally selects a Dart SDK directory. When omitted, the
  /// reader locates the SDK from the running Dart or Flutter executable.
  ///
  /// Input collections are copied, deduplicated and made immutable. Malformed
  /// URIs or package names throw [ArgumentError]. Permissions are checked for
  /// each consulted import/export URI; allowing a facade alone does not permit
  /// all of its dependencies.
  factory ReferenceImportOptions({
    Iterable<String> sdkLibraries = _defaultSdkLibraries,
    Iterable<String> packageLibraries = const [],
    Iterable<String> packages = const [],
    String? sdkPath,
  }) {
    // Preserve SDK lookup priority while discarding duplicate library entries.
    final sdk = sdkLibraries.toSet().toList();
    // Stable ordering gives equivalent package configurations identical keys.
    final libraries = packageLibraries.toSet().toList()..sort();
    final names = packages.toSet().toList()..sort();
    for (final value in sdk) {
      if (!_validLibrary(value, 'dart')) {
        throw ArgumentError.value(value, 'sdkLibraries', 'Expected a dart: library URI');
      }
    }
    for (final value in libraries) {
      if (!_validLibrary(value, 'package')) {
        throw ArgumentError.value(value, 'packageLibraries', 'Expected a package: library URI');
      }
    }
    for (final name in names) {
      if (!_RegexPatterns.packageName.hasMatch(name)) {
        throw ArgumentError.value(name, 'packages', 'Expected a package name');
      }
    }
    return ReferenceImportOptions._(
      sdkLibraries: List.unmodifiable(sdk),
      packageLibraries: List.unmodifiable(libraries),
      packages: List.unmodifiable(names),
      sdkPath: sdkPath == null ? null : p.normalize(p.absolute(sdkPath)),
    );
  }

  /// Permits the four default SDK libraries and no package libraries.
  ///
  /// The SDK directory is detected only when a permitted source is first read.
  const ReferenceImportOptions.defaults() : sdkLibraries = _defaultSdkLibraries, packageLibraries = const [], packages = const [], sdkPath = null;

  /// Disables SDK and package consultation without affecting project source files.
  const ReferenceImportOptions.none() : sdkLibraries = const [], packageLibraries = const [], packages = const [], sdkPath = null;

  const ReferenceImportOptions._({required this.sdkLibraries, required this.packageLibraries, required this.packages, required this.sdkPath});

  /// Exact permitted `dart:` URIs, in query lookup order.
  final List<String> sdkLibraries;

  /// Exact permitted `package:` URIs, including each library's `.dart` path.
  final List<String> packageLibraries;

  /// Package names whose libraries are prepared at the first content query.
  final List<String> packages;

  /// Explicit Dart SDK root directory, overriding automatic Dart/Flutter detection.
  ///
  /// The configurable factory stores an absolute normalized path. This is the
  /// directory containing the SDK's `lib` folder, rather than the `dart` binary.
  final String? sdkPath;

  /// Import-cache key for this allowlist and SDK path.
  ///
  /// Equivalent sets of permissions share a key regardless of input ordering;
  /// changing permissions or the SDK directory creates a separate snapshot.
  String get cacheKey {
    // Lookup order may prioritize common libraries; cache identity is unordered.
    final sdk = sdkLibraries.toList()..sort();
    return jsonEncode([sdk, packageLibraries, packages, sdkPath]);
  }

  /// Whether the library URI [value] is well-formed and permitted.
  ///
  /// SDK URIs require an exact entry. Package URIs match either an exact library
  /// entry or a permitted package name. File URIs and malformed paths are denied.
  bool allows(String value) {
    if (_validLibrary(value, 'dart')) {
      return sdkLibraries.contains(value);
    }
    if (!_validLibrary(value, 'package')) {
      return false;
    }
    return packageLibraries.contains(value) || packages.contains(Uri.parse(value).pathSegments.first);
  }

  static bool _validLibrary(String value, String scheme) {
    final uri = Uri.tryParse(value);
    if (uri == null || uri.scheme != scheme || uri.hasAuthority || uri.hasQuery || uri.hasFragment || uri.toString() != value) {
      return false;
    }
    final segments = uri.pathSegments;
    if (segments.isEmpty || segments.any((part) => part.isEmpty || part == '.' || part == '..' || part.contains(r'\') || part.contains('/'))) {
      return false;
    }
    return scheme == 'dart'
        ? segments.length == 1 && _RegexPatterns.packageName.hasMatch(segments.single)
        : segments.length > 1 && _RegexPatterns.packageName.hasMatch(segments.first) && segments.last.endsWith('.dart');
  }
}
