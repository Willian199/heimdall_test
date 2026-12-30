import 'dart:io';

import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;

/// Directory shared by the SDK or package entries of a single import.
@internal
final class ReferenceRoot {
  /// Pins the physical directory for the lifetime of this import.
  ReferenceRoot(String path) : _configured = path;

  final String _configured;
  late final String _resolved = Directory(_configured).resolveSymbolicLinksSync();

  /// SDK manifest paths are relative to the configured directory.
  File? sdkEntry(String path) => _file(_configured, path);

  /// Resolves decoded package or part segments under the physical directory.
  File? file(Iterable<String> segments, {String? from, bool allowLinks = true}) {
    // A drive prefix or an alternate data stream is not a source path segment.
    if (Platform.isWindows && segments.any((segment) => segment.contains(':'))) {
      return null;
    }
    final path = p.normalize(p.joinAll([from ?? _resolved, ...segments]));
    return _file(_resolved, path, allowLinks: allowLinks);
  }

  File? _file(String base, String path, {bool allowLinks = true}) {
    if (!path.endsWith('.dart') || !p.isWithin(base, path)) {
      return null;
    }
    final file = File(path);
    if (!file.existsSync()) {
      return null;
    }
    final target = file.resolveSymbolicLinksSync();
    if (!allowLinks && target != path) {
      return null;
    }
    return p.isWithin(_resolved, target) ? File(target) : null;
  }
}
