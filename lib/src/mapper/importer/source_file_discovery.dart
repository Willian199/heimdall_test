import 'dart:collection';
import 'dart:io';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:path/path.dart' as p;

/// Discovers accepted Dart files with their own package and language context.
final class SourceFileDiscovery {
  /// Uses directory filters for traversal and all file filters before parsing.
  const SourceFileDiscovery(this._options);

  final List<ImportOption> _options;

  /// Walks a scan root without following directory symlink cycles.
  Iterable<({File file, ImportPackageContext context})> discover(String root, ImportPackageContext context) =>
      _includesDirectory(root) ? _walk(Directory(root), context, HashSet(equals: p.equals, hashCode: p.hash)) : const [];

  bool _includesDirectory(String path) => _options.whereType<DirectoryImportOption>().every((option) => option.includesDirectory(path));

  Iterable<({File file, ImportPackageContext context})> _walk(
    Directory directory,
    ImportPackageContext context,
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
          final childContext = File(p.join(entry.path, 'pubspec.yaml')).existsSync() ? ImportPackageContext.resolve(entry.path) : context;
          yield* _walk(entry, childContext, ancestors);
        } else if (entry is File && entry.path.endsWith('.dart') && _includes(entry, context)) {
          yield (file: entry, context: context);
        }
      }
    } finally {
      ancestors.remove(canonicalPath);
    }
  }

  bool _includes(File file, ImportPackageContext context) {
    final relativePath = normalizePath(p.relative(file.path, from: context.packageRootPath));
    return _options.every((option) {
      return option is PackageRelativeImportOption ? option.includesRelativePath(relativePath) : option.includes(file.path);
    });
  }
}
