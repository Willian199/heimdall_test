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
  /// Equivalent configurations should use equal keys; filters that select
  /// different files must use different keys to avoid sharing a snapshot.
  String get cacheKey;

  /// Whether the discovered file at [absolutePath] may enter the project.
  ///
  /// [absolutePath] is a filesystem path, not a package URI. The importer
  /// requires every configured option to accept the file before parsing it.
  bool includes(String absolutePath);
}

/// Import option evaluated relative to the package root by the importer.
abstract interface class PackageRelativeImportOption implements ImportOption {
  /// Whether [relativePath], measured from the package root, may be imported.
  ///
  /// The importer uses this method instead of [includes] for package-relative
  /// options, so scanning a subdirectory does not change their package boundary.
  bool includesRelativePath(String relativePath);
}

/// Optional directory pruning in addition to the ordinary per-file filter.
/// File predicates are never called with directory paths.
abstract interface class DirectoryImportOption implements ImportOption {
  /// Whether discovery should enter this absolute directory path.
  bool includesDirectory(String absolutePath);
}

/// Excludes directory names before traversing their contents.
///
/// For example, `ExcludeDirectoriesImportOption(['build', '.dart_tool'])`
/// skips those directory segments. No directories are excluded by default.
final class ExcludeDirectoriesImportOption implements DirectoryImportOption {
  /// Copies and validates literal directory names, without separators or globs.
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

  @override
  String get cacheKey => 'exclude-directories:${jsonEncode(names)}';

  @override
  bool includesDirectory(String absolutePath) => !normalizePath(absolutePath).split('/').any(names.contains);

  @override
  bool includes(String absolutePath) {
    final segments = normalizePath(absolutePath).split('/');
    return !segments.take(segments.length - 1).any(names.contains);
  }
}

/// Includes every discovered `.dart` file.
///
/// Use this option alone when no generated-file or test-file filtering is desired.
/// It cannot override an exclusion made by another option in the same list.
final class IncludeAllImportOption implements ImportOption {
  /// Creates an option that includes every discovered Dart file.
  const IncludeAllImportOption();

  @override
  String get cacheKey => 'include-all';

  @override
  bool includes(String absolutePath) => true;
}

/// Excludes test files from the analysis scope.
///
/// A file is excluded when it is under `/test/` or ends with `_test.dart`.
final class ExcludeTestsImportOption implements PackageRelativeImportOption, DirectoryImportOption {
  /// Creates an option that excludes test files.
  const ExcludeTestsImportOption();

  @override
  String get cacheKey => 'exclude-tests';

  @override
  bool includesDirectory(String absolutePath) => normalizePath(absolutePath).split('/').last != 'test';

  @override
  bool includes(String absolutePath) => includesRelativePath(absolutePath);

  @override
  bool includesRelativePath(String relativePath) {
    final normalized = normalizePath(relativePath);
    return !normalized.startsWith('test/') && !normalized.contains('/test/') && !normalized.endsWith('_test.dart');
  }
}

/// Includes only Dart files under a `lib/` path segment.
///
final class IncludeLibraryImportOption implements PackageRelativeImportOption {
  /// Creates an option that includes only Dart files under `lib/`.
  const IncludeLibraryImportOption();

  @override
  String get cacheKey => 'include-library';

  @override
  bool includes(String absolutePath) => includesRelativePath(absolutePath);

  @override
  bool includesRelativePath(String relativePath) {
    final normalized = normalizePath(relativePath);
    return (normalized.startsWith('lib/') || normalized.contains('/lib/')) && normalized.endsWith('.dart');
  }
}

/// Excludes common generated Dart files.
///
/// Files ending in `.g.dart`, `.freezed.dart`, `.gr.dart`, `.gen.dart`, or
/// `.mocks.dart` are skipped. Use [additionalSuffixes] to extend this list.
final class ExcludeGeneratedDartImportOption implements ImportOption {
  /// Creates an option that excludes generated Dart files.
  ///
  /// [additionalSuffixes] adds literal, case-sensitive suffixes to the defaults;
  /// it does not replace them. For example, `.mapper.dart` excludes generated
  /// mapper files. The list is copied and exposed as an immutable snapshot.
  /// Suffixes must be non-empty; checked on construction with assertions enabled.
  ExcludeGeneratedDartImportOption({List<String> additionalSuffixes = const []})
    : assert(!additionalSuffixes.contains(''), 'additionalSuffixes must not contain empty suffixes.'),
      additionalSuffixes = List.unmodifiable(additionalSuffixes);

  /// Creates a constant option using only the built-in generated suffixes.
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

  @override
  String get cacheKey => 'exclude-generated-dart:${jsonEncode(additionalSuffixes)}';

  @override
  bool includes(String absolutePath) {
    final normalized = normalizePath(absolutePath);
    return !_defaultSuffixes.any(normalized.endsWith) && !additionalSuffixes.any(normalized.endsWith);
  }
}

/// Creates an import option from a custom path predicate.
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

  /// Explicit behavior key; null selects the predicate's function identity.
  final String? _cacheKey;

  @override
  String get cacheKey => _cacheKey ?? '$PathPredicateImportOption:${identityHashCode(predicate)}';

  @override
  bool includes(String absolutePath) => predicate(absolutePath);
}
