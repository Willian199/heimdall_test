import 'dart:convert';

import 'package:heimdall_test/src/util/extension/uri_extension.dart';
import 'package:path/path.dart' as p;

const _defaultSdkLibraries = ['dart:core', 'dart:async', 'dart:collection', 'dart:typed_data'];

/// Permissions and SDK selection for external library consultation.
///
/// `ImportOption` selects the Dart files that rules check. These options
/// select the SDK and dependency libraries used to resolve types in those
/// files. Reference libraries stay outside the rule selection.
///
/// SDK and exact package entries are parsed during import to register parts.
/// A whole-package selection fixes the package root during import and discovers
/// each library on first use. Imports and exports require their own permissions.
final class ReferenceImportOptions {
  /// Creates an immutable allowlist. Library entries must be `dart:` or
  /// `package:` URIs. Use package names for whole-package entries.
  ///
  /// [sdkLibraries] permits exact SDK library URIs. The default includes
  /// `dart:core`, `dart:async`, `dart:collection` and `dart:typed_data`.
  /// [packageLibraries] permits exact package library URIs, for example
  /// `package:collection/collection.dart`. The default list is empty.
  /// [packages] permits every valid library URI within the named packages,
  /// for example `collection`, and defaults to empty.
  /// [sdkPath] selects a Dart SDK directory. [sdkLibrariesPath] selects a
  /// library manifest directly, skipping SDK discovery. Its directory supplies
  /// the SDK library root. Omit both to locate the SDK from the executable.
  /// [packageConfigPath] replaces the search for a package configuration.
  /// Explicit paths are relative to the working directory or absolute.
  /// They are read only when the corresponding allowlist is nonempty.
  ///
  /// Input collections are copied, deduplicated and made immutable. Malformed
  /// URIs or package names throw [ArgumentError]. Permissions are checked for
  /// each import and export. A library's dependencies need their own permission.
  factory ReferenceImportOptions({
    Iterable<String> sdkLibraries = _defaultSdkLibraries,
    Iterable<String> packageLibraries = const [],
    Iterable<String> packages = const [],
    String? sdkPath,
    String? sdkLibrariesPath,
    String? packageConfigPath,
  }) {
    if (sdkPath != null && sdkLibrariesPath != null) {
      throw ArgumentError('Specify either sdkPath or sdkLibrariesPath.');
    }

    // Preserve SDK lookup priority while discarding duplicate library entries.
    final sdk = sdkLibraries.toSet().toList();
    // Stable ordering gives equivalent package configurations identical keys.
    final libraries = packageLibraries.toSet().toList()..sort();
    final names = packages.toSet().toList()..sort();

    for (final value in sdk) {
      if (ReferenceImportOptions._validatedLibraryUri(value, 'dart') == null) {
        throw ArgumentError.value(value, 'sdkLibraries', 'Expected a dart: library URI');
      }
    }

    for (final value in libraries) {
      if (ReferenceImportOptions._validatedLibraryUri(value, 'package') == null) {
        throw ArgumentError.value(value, 'packageLibraries', 'Expected a package: library URI');
      }
    }

    for (final name in names) {
      if (!SourceUriSyntax.isValidPackageName(name)) {
        throw ArgumentError.value(name, 'packages', 'Expected a package name');
      }
    }

    return ReferenceImportOptions._(
      sdkLibraries: List.unmodifiable(sdk),
      packageLibraries: List.unmodifiable(libraries),
      packages: List.unmodifiable(names),
      sdkPath: sdkPath == null ? null : p.normalize(p.absolute(sdkPath)),
      sdkLibrariesPath: sdkLibrariesPath == null ? null : p.normalize(p.absolute(sdkLibrariesPath)),
      packageConfigPath: packageConfigPath == null ? null : p.normalize(p.absolute(packageConfigPath)),
    );
  }

  /// Permits the four default SDK libraries and no package libraries.
  ///
  /// The importer locates the SDK before publishing the project.
  const ReferenceImportOptions.defaults() : this._(sdkLibraries: _defaultSdkLibraries);

  /// Disables SDK and package consultation without affecting project source files.
  ///
  /// The importer skips SDK and dependency metadata and source files.
  /// Local file filters and `pubspec.yaml` discovery remain unchanged.
  /// Types that require external declarations may remain unresolved.
  const ReferenceImportOptions.none() : this._(sdkLibraries: const []);

  const ReferenceImportOptions._({
    required this.sdkLibraries,
    this.packageLibraries = const [],
    this.packages = const [],
    this.sdkPath,
    this.sdkLibrariesPath,
    this.packageConfigPath,
  });

  /// Exact permitted `dart:` URIs, in query lookup order.
  final List<String> sdkLibraries;

  /// Exact permitted `package:` URIs, including each library's `.dart` path.
  final List<String> packageLibraries;

  /// Packages whose libraries are resolved individually on first use.
  /// An entry also listed in [packageLibraries] is bound during import.
  final List<String> packages;

  /// Explicit Dart SDK root directory, overriding automatic Dart/Flutter detection.
  ///
  /// The configurable factory stores an absolute normalized path. This is the
  /// directory containing the SDK's `lib` folder, rather than the `dart` binary.
  final String? sdkPath;

  /// Explicit SDK library manifest, ignored when [sdkLibraries] is empty.
  final String? sdkLibrariesPath;

  /// Explicit package configuration, ignored when both package lists are empty.
  final String? packageConfigPath;

  /// Import-cache key for the allowed libraries and metadata paths.
  ///
  /// Equivalent sets of permissions share a key regardless of input ordering.
  /// Changing permissions or a metadata path creates a separate snapshot.
  String get cacheKey {
    // The cache key ignores lookup order.
    final sdk = sdkLibraries.toList()..sort();
    return jsonEncode([sdk, packageLibraries, packages, sdkPath, sdkLibrariesPath, packageConfigPath]);
  }

  /// Whether the library URI [value] is well-formed and permitted.
  ///
  /// SDK URIs require an exact entry. Package URIs match either an exact library
  /// entry or a permitted package name. File URIs and malformed paths are denied.
  /// This check performs no I/O. A permitted library may still be unavailable.
  bool allows(String value) {
    if (sdkLibraries.contains(value) || packageLibraries.contains(value)) {
      return true;
    }

    const prefix = 'package:';
    if (packages.isEmpty || !value.startsWith(prefix)) {
      return false;
    }

    // Package names are canonical ASCII identifiers. Reject other packages
    // before parsing the path, without allocating a substring for each lookup.
    final nameEnd = value.indexOf('/', prefix.length);
    if (nameEnd <= prefix.length) {
      return false;
    }

    final nameLength = nameEnd - prefix.length;
    for (final name in packages) {
      if (name.length == nameLength && value.startsWith(name, prefix.length)) {
        return ReferenceImportOptions._validatedLibraryUri(value, 'package') != null;
      }
    }
    return false;
  }

  static Uri? _validatedLibraryUri(String value, String scheme) {
    final uri = Uri.tryParse(value);

    if (uri == null || uri.scheme != scheme || uri.toString() != value) {
      return null;
    }

    final segments = uri.sourcePathSegments;

    if (segments == null || segments.isEmpty) {
      return null;
    }

    if (!SourceUriSyntax.isValidPackageName(segments.first)) {
      return null;
    }

    if (scheme == 'dart') {
      return segments.length == 1 ? uri : null;
    }

    return segments.last.endsWith('.dart') ? uri : null;
  }
}
