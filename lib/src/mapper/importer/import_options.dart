import 'dart:convert';

import 'package:heimdall_test/heimdall_test.dart';

/// Filter applied before a Dart file is parsed by Heimdall.
///
/// Use import options to narrow the analyzed source tree by skipping tests,
/// generated files, build folders, or any path that should not participate in
/// architecture rules.
///
/// Example:
/// ```dart
/// final project = const HeimdallFileImporter(
///   importOptions: [ExcludeTestsImportOption()],
/// ).importPath();
/// ```
abstract interface class ImportOption {
  /// Describes this filter's behavior in an imported project's cache key.
  ///
  /// Equivalent configurations should use equal keys. Filters that select
  /// different files must use different keys to avoid sharing a snapshot.
  String get cacheKey;

  /// Whether the discovered file at [absolutePath] may enter the project.
  ///
  /// [absolutePath] is a filesystem path, not a package URI. The importer
  /// requires every configured option to accept the file before parsing it.
  bool includes(String absolutePath);
}

/// File filter whose path is measured from the owning package's root.
///
/// Discovery calls [includesRelativePath] instead of [includes] for these options.
/// This keeps `lib/` and `test/` meaningful when the scan starts in a subdirectory
/// or crosses into a nested package. Ordinary [ImportOption] implementations
/// receive absolute paths and can instead filter by their full location.
abstract interface class PackageRelativeImportOption implements ImportOption {
  /// Whether [relativePath], measured from the package root, may be imported.
  ///
  /// The importer uses this method instead of [includes] for package-relative
  /// options, so scanning a subdirectory does not change their package boundary.
  bool includesRelativePath(String relativePath);
}

/// Filter that can stop traversal before a directory's contents are inspected.
///
/// Discovery checks [includesDirectory] before reading nested package metadata
/// or visiting children. Returning false skips the whole subtree. A false result
/// from [ImportOption.includes] only rejects an individual file. Implementations
/// still provide the file predicate, which is never called with directory paths.
abstract interface class DirectoryImportOption implements ImportOption {
  /// Whether discovery should enter this absolute directory path.
  ///
  /// Called for the scan root and each child directory before traversal. Every
  /// directory option must accept the path. Returning false also skips all
  /// nested manifests and source files beneath it.
  bool includesDirectory(String absolutePath);
}

/// Excludes directory names before traversing their contents.
///
/// For example, `ExcludeDirectoriesImportOption(['build', '.dart_tool'])`
/// skips those directory segments. No directories are excluded by default.
/// Both directory and file checks use literal, case-sensitive path segments.
/// This option does not interpret names as path patterns.
final class ExcludeDirectoriesImportOption implements DirectoryImportOption {
  /// Copies and validates literal directory names, without separators or globs.
  ///
  /// Duplicate names are removed and the immutable result is sorted, giving
  /// equivalent configurations the same cache key. Empty names, `.`/`..`, path
  /// separators and `*` cause an [ArgumentError].
  factory ExcludeDirectoriesImportOption(Iterable<String> names) {
    final values = names.toSet().toList()..sort();

    for (final name in values) {
      if (name.isEmpty || name == '.' || name == '..' || name.contains('/') || name.contains(r'\') || name.contains('*')) {
        throw ArgumentError.value(name, 'names', 'Expected a literal directory name');
      }
    }

    return ExcludeDirectoriesImportOption._(List.unmodifiable(values));
  }

  const ExcludeDirectoriesImportOption._(this.names);

  /// Immutable directory names excluded at any depth.
  final List<String> names;

  /// Identifies the sorted set of excluded directory names in the project cache.
  ///
  /// Name ordering and duplicates in the constructor input do not affect the key.
  @override
  String get cacheKey => 'exclude-directories:${jsonEncode(names)}';

  /// Accepts a directory only when none of its path segments is excluded.
  ///
  /// The entire absolute path is checked, so a matching ancestor also rejects
  /// the subtree before discovery reads its contents.
  @override
  bool includesDirectory(String absolutePath) => !PathMatcher.normalizePath(absolutePath).split('/').any(names.contains);

  /// Applies the directory-name exclusion to the parent segments of a file.
  ///
  /// The final filename is ignored: excluding `build` rejects `build/item.dart`
  /// but does not reject a file solely because its filename matches a name.
  @override
  bool includes(String absolutePath) {
    final segments = PathMatcher.normalizePath(absolutePath).split('/');
    return !segments.take(segments.length - 1).any(names.contains);
  }
}

/// Includes every discovered `.dart` file.
///
/// Use this option alone when no generated-file or test-file filtering is desired.
/// It cannot override an exclusion made by another option in the same list.
final class IncludeAllImportOption implements ImportOption {
  /// Creates a filter that places no further restriction on discovered files.
  ///
  /// Discovery still selects `.dart` files only. Other configured filters keep
  /// their effect because options are combined with AND.
  const IncludeAllImportOption();

  /// Uses a fixed cache identity because the filter has no configuration.
  ///
  /// All instances impose the same unrestricted file predicate.
  @override
  String get cacheKey => 'include-all';

  /// Always accepts [absolutePath] without inspecting the file or its contents.
  ///
  /// The importer decides whether the path is a discovered Dart source before
  /// applying this predicate. Acceptance does not override another filter.
  @override
  bool includes(String absolutePath) => true;
}

/// Excludes test files from the analysis scope.
///
/// A file is excluded when it is under `/test/` or ends with `_test.dart`.
/// The directory check also prunes directories named `test`.
/// The package-relative file check catches test suffixes elsewhere in the tree.
final class ExcludeTestsImportOption implements PackageRelativeImportOption, DirectoryImportOption {
  /// Creates the standard test-directory and test-filename exclusion.
  ///
  /// Matching uses literal, case-sensitive `test` segments and `_test.dart`
  /// suffixes. This option has no configurable directory names or suffixes.
  const ExcludeTestsImportOption();

  /// Uses the fixed identity of the standard test exclusion.
  ///
  /// All instances apply the same directory and filename rules.
  @override
  String get cacheKey => 'exclude-tests';

  /// Prevents traversal into a directory whose final segment is `test`.
  ///
  /// Discovery checks every visited directory, so a rejected test directory's
  /// descendants are never inspected. Other directories remain eligible.
  @override
  bool includesDirectory(String absolutePath) => PathMatcher.normalizePath(absolutePath).split('/').last != 'test';

  /// Applies the test-segment and suffix checks to an absolute file path.
  ///
  /// Uses the same matching as [includesRelativePath]. During discovery, the
  /// package-relative method is used instead to respect the owning package.
  @override
  bool includes(String absolutePath) => includesRelativePath(absolutePath);

  /// Rejects `test/` segments and filenames ending in `_test.dart`.
  ///
  /// [relativePath] starts at the owning package, so `test/helper.dart` is
  /// excluded even when it lacks the test suffix. Separators are normalized.
  @override
  bool includesRelativePath(String relativePath) {
    final normalized = PathMatcher.normalizePath(relativePath);
    return !normalized.startsWith('test/') && !normalized.contains('/test/') && !normalized.endsWith('_test.dart');
  }
}

/// Includes only Dart files under a `lib/` path segment.
///
/// Unlike [ExcludeTestsImportOption], which removes test locations, this filter
/// positively requires `lib/`: files in `bin/`, `tool/` or other directories
/// without that segment are excluded even if they are not tests.
final class IncludeLibraryImportOption implements PackageRelativeImportOption {
  /// Creates the package-relative library-directory restriction.
  ///
  /// The scan can start at the package root or a subdirectory. Discovery
  /// evaluates the path from the owning package root.
  const IncludeLibraryImportOption();

  /// Uses a fixed identity for the `lib/` segment and `.dart` suffix requirement.
  ///
  /// Every instance has the same behavior and therefore the same cache key.
  @override
  String get cacheKey => 'include-library';

  /// Applies the library-segment check to an absolute file path.
  ///
  /// Discovery uses [includesRelativePath] instead, so an unrelated ancestor
  /// directory named `lib` does not qualify a source outside its package's lib.
  @override
  bool includes(String absolutePath) => includesRelativePath(absolutePath);

  /// Accepts `.dart` paths with a literal `lib/` segment inside the package.
  ///
  /// For example, `lib/src/item.dart` is accepted and `bin/main.dart` is rejected.
  /// Matching is case-sensitive after normalizing path separators.
  @override
  bool includesRelativePath(String relativePath) {
    final normalized = PathMatcher.normalizePath(relativePath);
    return (normalized.startsWith('lib/') || normalized.contains('/lib/')) && normalized.endsWith('.dart');
  }
}

/// Excludes common generated Dart files.
///
/// Files ending in `.g.dart`, `.freezed.dart`, `.gr.dart`, `.gen.dart`, or
/// `.mocks.dart` are skipped. Use [additionalSuffixes] to extend this list.
/// This is a per-file check: directories are still traversed, unlike with
/// [ExcludeDirectoriesImportOption]. It is the importer's default exclusion.
final class ExcludeGeneratedDartImportOption implements ImportOption {
  /// Creates an option that excludes generated Dart files.
  ///
  /// [additionalSuffixes] adds literal, case-sensitive suffixes to the defaults.
  /// For example, `.mapper.dart` excludes generated
  /// mapper files. The list is copied and exposed as an immutable snapshot.
  /// When assertions are enabled, the constructor rejects empty suffixes.
  ExcludeGeneratedDartImportOption({List<String> additionalSuffixes = const []})
    : assert(!additionalSuffixes.contains(''), 'additionalSuffixes must not contain empty suffixes.'),
      additionalSuffixes = List.unmodifiable(additionalSuffixes);

  /// Creates a constant option using only the built-in generated suffixes.
  ///
  /// Equivalent to the configurable constructor with no additional suffixes,
  /// and suitable for constant importer configurations.
  const ExcludeGeneratedDartImportOption.defaults() : additionalSuffixes = const [];

  static const _defaultSuffixes = [
    '.g.dart',
    '.freezed.dart',
    '.gr.dart',
    '.gen.dart',
    '.mocks.dart',
  ];

  /// Immutable additional suffixes excluded alongside the five built-in suffixes.
  final List<String> additionalSuffixes;

  /// Includes additional suffixes in the generated-file filter's cache identity.
  ///
  /// The supplied suffix order is preserved in the key. Different keys can
  /// therefore describe filters that happen to accept the same set of files.
  @override
  String get cacheKey => 'exclude-generated-dart:${jsonEncode(additionalSuffixes)}';

  /// Rejects paths ending in any built-in or additional generated suffix.
  ///
  /// Suffixes are literal and case-sensitive. This method examines the normalized
  /// path only. It does not read generated-code markers from file contents.
  @override
  bool includes(String absolutePath) {
    final normalized = PathMatcher.normalizePath(absolutePath);
    return !_defaultSuffixes.any(normalized.endsWith) && !additionalSuffixes.any(normalized.endsWith);
  }
}

/// Adapts an application-provided path predicate to an import file filter.
///
/// Use this for selection that the built-in suffix and directory options do not
/// express. The callback receives absolute file paths and performs no directory
/// pruning. Its cache identity must track changes to its selection behavior.
final class PathPredicateImportOption implements ImportOption {
  /// Creates a path predicate import option.
  ///
  /// [predicate] receives an absolute discovered file path and returns `true`
  /// to retain it. It runs before parsing and combines with other filters by AND.
  ///
  /// [cacheKey] is an optional stable name for the predicate's behavior. Equal
  /// keys permit snapshot reuse across different predicate function instances.
  /// Without a key, function identity distinguishes predicates. Use different
  /// keys when captured values change which files the predicate accepts.
  const PathPredicateImportOption(this.predicate, {String? cacheKey}) : _cacheKey = cacheKey;

  /// Function that decides whether an absolute path should be included.
  final bool Function(String absolutePath) predicate;

  /// Explicit cache key. A null key uses the predicate's function identity.
  final String? _cacheKey;

  /// Returns the explicit behavior key, or a key based on callback identity.
  ///
  /// Captured mutable values are not inspected. Change the explicit key or clear
  /// the project cache when those values change the accepted source selection.
  @override
  String get cacheKey => _cacheKey ?? '$PathPredicateImportOption:${identityHashCode(predicate)}';

  /// Returns the result of invoking [predicate] with [absolutePath].
  ///
  /// Discovery calls this only for candidate Dart files. Callback exceptions
  /// propagate and abort that import. This adapter does not read the file itself.
  @override
  bool includes(String absolutePath) => predicate(absolutePath);
}
