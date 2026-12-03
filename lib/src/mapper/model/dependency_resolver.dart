import 'package:heimdall_test/heimdall_test.dart';
import 'package:path/path.dart' as p;

/// Resolves directives against source snapshots without accessing the filesystem.
final class DependencyResolver {
  /// Creates a resolver with fallback package metadata for manual snapshots.
  const DependencyResolver(this._filesByPath, this._defaultPackage);

  final Map<String, HeimdallSourceFile> _filesByPath;
  final HeimdallPackage _defaultPackage;

  /// Resolves every URI branch while retaining its original text and target.
  HeimdallDependency resolve(Directive node, HeimdallSourceFile file) {
    final namedPartOf = node is PartOfDirective && node.uri == null;
    final targets = [
      if (!namedPartOf)
        for (final uri in node.targetUris)
          if (_resolveUri(file, uri) case final path?) (uri: uri, path: path, file: _filesByPath[path]),
    ];
    final primaryPath = namedPartOf ? null : _resolveUri(file, node.targetUri);
    return HeimdallDependency(
      node: node,
      file: file,
      targetPath: primaryPath,
      targetFile: primaryPath == null ? null : _filesByPath[primaryPath],
      targetPaths: targets.map((target) => target.path).toSet().toList(),
      targetFiles: targets.map((target) => target.file).whereType<HeimdallSourceFile>().toSet().toList(),
      resolvedTargets: [
        for (final target in targets)
          if (target.file case final targetFile?) HeimdallDependencyTarget(uri: target.uri, path: target.path, file: targetFile),
      ],
    );
  }

  String? _resolveUri(HeimdallSourceFile file, String? value) {
    if (value == null || value.isEmpty || value.contains(r'\')) {
      return null;
    }
    final uri = Uri.tryParse(value);
    if (uri == null || uri.hasQuery || uri.hasFragment || uri.hasAuthority || uri.path.isEmpty) {
      return null;
    }
    final segments = uri.pathSegments;
    if (segments.any((segment) => segment.contains('/') || segment.contains(r'\') || segment.contains('\u0000'))) {
      return null;
    }
    if (uri.scheme == 'package') {
      final package = file.package ?? _defaultPackage;
      if (segments.length < 2 || segments.first != package.name || segments.any((segment) => segment.isEmpty || segment == '.' || segment == '..')) {
        return null;
      }
      return p.normalize(p.joinAll([package.rootPath, 'lib', ...segments.skip(1)]));
    }
    if (uri.hasScheme || uri.path.startsWith('/')) {
      return null;
    }
    return p.normalize(Uri.file(file.absolutePath).resolveUri(uri).toFilePath());
  }
}
