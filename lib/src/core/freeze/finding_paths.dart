import 'package:heimdall_test/src/core.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;

/// Canonicalizes locations for freeze baseline identities.
///
/// A source at `C:/repo/lib/a.dart`, imported from `lib`, is stored as `a.dart`,
/// just as in a Linux or macOS checkout. The scan root is identified separately
/// relative to the package, so changing it produces new finding identities.
/// Path syntax follows the supplied roots; resolution never reads the filesystem
/// or interprets relative findings against the process working directory.
@internal
final class FindingPaths {
  /// Reuses the snapshot's imported paths and local source index.
  FindingPaths(HeimdallProject project)
    : packageRoot = project.packageRootPath,
      scanRoot = project.rootPath,
      _project = project,
      _explicitFiles = const [];

  /// Uses explicit roots when only lexical path resolution is needed.
  FindingPaths.forRoots({
    required this.packageRoot,
    String? scanRoot,
    Iterable<HeimdallSourceFile> files = const [],
  }) : scanRoot = scanRoot ?? packageRoot,
       _project = null,
       _explicitFiles = files;

  final String packageRoot;
  final String scanRoot;
  final Iterable<HeimdallSourceFile> _explicitFiles;
  final HeimdallProject? _project;

  static final _drive = RegExp('^[A-Za-z]:');

  late final p.Context _context = _createContext();
  late final String _packageRoot = _context.normalize(packageRoot);
  late final String _root = _absolute(scanRoot, _context, _packageRoot);

  p.Context _createContext() {
    final windows = _drive.hasMatch(packageRoot) || packageRoot.startsWith(r'\\') || packageRoot.startsWith('//');
    return p.Context(style: windows ? p.Style.windows : p.Style.posix, current: packageRoot);
  }

  /// Portable package-relative scan root; `.` denotes the package itself.
  late final String scopeRoot = _relative(_root, _context, _packageRoot);

  /// Whether a stored path is normalized, relative and contained in its root.
  static bool isRelativePath(Object? value, {bool allowRoot = true}) {
    if (value is! String || value.isEmpty || _drive.hasMatch(value) || value.contains(r'\') || value.contains('\u0000')) {
      return false;
    }

    if (value == '.') {
      return allowRoot;
    }
    // Stored paths already use POSIX separators. Validate their segments
    // directly instead of normalizing each baseline path again on every rule.
    for (final segment in value.split('/')) {
      if (segment.isEmpty || segment == '.' || segment == '..') {
        return false;
      }
    }

    return true;
  }

  /// Returns a normalized path relative to the imported scan root.
  ///
  /// Relative inputs use the scan root. Absolute file inputs must belong to it.
  String relative(String path) => _nativeSource(path)?.relativePath ?? _relative(path, _context, _root);

  // Only exact imported paths can bypass lexical validation. The project
  // index also accepts aliases, and resolves relative keys against the cwd.
  HeimdallSourceFile? _nativeSource(String path) {
    if (!path.startsWith(scanRoot)) {
      return null;
    }
    final source = _project?.unitAtPath(path);
    return source?.absolutePath == path ? source : null;
  }

  String _relative(String path, p.Context context, String root) {
    final absolute = _absolute(path, context, root);
    return _relativeAbsolute(absolute, context, root);
  }

  String _relativeAbsolute(String absolute, p.Context context, String root) {
    if (!context.equals(root, absolute) && !context.isWithin(root, absolute)) {
      throw ArgumentError.value(absolute, 'filePath', 'must belong to the imported root');
    }

    final relative = context.relative(absolute, from: root).replaceAll(r'\', '/');
    return relative;
  }

  /// Returns a portable path, preserving spelling from a known Windows source.
  ///
  /// Case-only aliases are resolved only when unambiguous. Distinct source paths
  /// are never collapsed merely because their lowercase forms match.
  ({String path, HeimdallSourceFile? file}) resolve(String path, {required bool findSource}) {
    final native = _nativeSource(path);
    if (native != null) {
      return (path: native.relativePath, file: findSource ? native : null);
    }

    final context = _context;
    final absolute = _absolute(path, context, _root);
    // Project-level findings use the package directory, which may be above a
    // subtree scan. They have no individual file coverage.
    if (context.equals(absolute, _packageRoot)) {
      return (path: '.', file: null);
    }

    final result = _relativeAbsolute(absolute, context, _root);
    if (!findSource && context.style != p.Style.windows) {
      return (path: result, file: null);
    }
    final project = _project;
    if (project != null) {
      final source = project.unitAtPath(absolute);
      if (source == null || source.absolutePath == absolute || !project.referenceSources.hasLocalPathCollisions) {
        return (path: source?.relativePath ?? result, file: findSource ? source : null);
      }
    }

    // Explicit roots have no index. When imported paths collide, distinguish
    // exact spellings from ambiguous Windows case aliases.
    final source = _findSource(result);
    return (path: source?.path ?? result, file: findSource ? source?.file : null);
  }

  ({String path, HeimdallSourceFile file})? _findSource(String path) {
    ({String path, HeimdallSourceFile file})? alias;
    var ambiguous = false;
    final windows = _context.style == p.Style.windows;
    final folded = windows ? path.toLowerCase() : path;
    for (final file in _project?.files ?? _explicitFiles) {
      final source = _project == null ? _relative(file.absolutePath, _context, _root) : file.relativePath;
      if (source == path) {
        return (path: source, file: file);
      }
      if (windows && source.toLowerCase() == folded) {
        ambiguous = ambiguous || alias != null;
        alias = (path: source, file: file);
      }
    }
    return ambiguous ? null : alias;
  }

  String _absolute(String input, p.Context context, String root) {
    final windows = context.style == p.Style.windows;
    var path = input;
    if (path.startsWith('file:')) {
      path = Uri.parse(path).toFilePath(windows: windows);
    }
    path = path.replaceAll(r'\', '/');
    if (!windows && (_drive.hasMatch(path) || path.startsWith('//'))) {
      throw ArgumentError.value(
        input,
        'filePath',
        'absolute path style differs from the snapshot root',
      );
    }

    if (windows && (_drive.hasMatch(path) && !p.windows.isAbsolute(path) || path.startsWith('/') && !path.startsWith('//'))) {
      throw ArgumentError.value(
        input,
        'filePath',
        'use a drive-qualified or UNC absolute path, or a scan-relative path',
      );
    }

    if (windows) {
      path = path.replaceAll('/', r'\');
    }

    return context.normalize(context.isAbsolute(path) ? path : context.join(root, path));
  }
}
