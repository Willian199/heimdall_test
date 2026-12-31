/// @docImport 'package:heimdall_test/src/mapper/importer/source_file_discovery.dart';
library;

import 'dart:collection';
import 'dart:io';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:path/path.dart' as p;

/// A selected Dart file paired with the package that supplies its configuration.
///
/// Discovery produces this record before reading the file's contents. The parser
/// uses the record's `package` for language features and assembly retains
/// the same package instance as the source's owner.
typedef DiscoveredDartSource = ({File file, HeimdallPackage package});

/// Traverses a source tree and selects Dart files before parsing begins.
///
/// Directory options prune traversal before nested metadata is read. File
/// options then decide whether each discovered `.dart` file is accepted.
/// Entering a directory with its own `pubspec.yaml` establishes a new package
/// owner and parser configuration for that subtree.
///
/// The importer reads selected files and manifests. Discovery guards against
/// ancestor symlink cycles while listing directories.
final class SourceFileDiscovery {
  /// Creates discovery using the supplied import filters.
  ///
  /// Every applicable option must accept a directory or file. Keep [_options]
  /// stable while enumerating [discover]. No files are visited at construction.
  const SourceFileDiscovery(this._options, this._readPackage);

  final HeimdallPackage Function(String root, File manifest) _readPackage;

  final List<ImportOption> _options;

  /// Lazily enumerates accepted files below the absolute directory [root].
  ///
  /// [package] owns the root. Nested manifests replace that owner for their
  /// subtrees. Package-relative filters receive paths from that package's root,
  /// while ordinary file filters receive absolute paths. A pruned root yields
  /// no files, and a directory already in the current ancestor chain is skipped.
  ///
  /// Results follow filesystem traversal order. `ProjectAssembler` orders the
  /// final snapshot by relative path. Each enumeration repeats discovery, and
  /// filesystem or package-metadata errors propagate during enumeration.
  Iterable<DiscoveredDartSource> discover(String root, HeimdallPackage package) sync* {
    if (!_includesDirectory(root)) {
      return;
    }

    final ancestors = HashSet<String>(equals: p.equals, hashCode: p.hash);
    yield* _walk(Directory(root), package, ancestors);
  }

  bool _includesDirectory(String path) => _options.whereType<DirectoryImportOption>().every((option) => option.includesDirectory(path));

  Iterable<DiscoveredDartSource> _walk(
    Directory directory,
    HeimdallPackage package,
    Set<String> ancestors,
  ) sync* {
    final canonicalPath = directory.resolveSymbolicLinksSync();

    if (!ancestors.add(canonicalPath)) {
      return;
    }

    try {
      for (final entry in directory.listSync()) {
        if (entry is Directory) {
          if (!_includesDirectory(entry.path)) {
            continue;
          }

          final childPackage = _packageForDirectory(entry, package);
          yield* _walk(entry, childPackage, ancestors);
          continue;
        }

        if (entry is! File || !entry.path.endsWith('.dart')) {
          continue;
        }

        if (_includesFile(entry, package)) {
          yield (file: entry, package: package);
        }
      }
    } finally {
      ancestors.remove(canonicalPath);
    }
  }

  HeimdallPackage _packageForDirectory(Directory directory, HeimdallPackage parentPackage) {
    final manifest = File(p.join(directory.path, 'pubspec.yaml'));

    if (!manifest.existsSync()) {
      return parentPackage;
    }

    return _readPackage(directory.path, manifest);
  }

  bool _includesFile(File file, HeimdallPackage package) {
    late final relativePath = PathMatcher.normalizePath(p.relative(file.path, from: package.rootPath));
    return _options.every((option) {
      if (option is PackageRelativeImportOption) {
        return option.includesRelativePath(relativePath);
      }

      return option.includes(file.path);
    });
  }
}
