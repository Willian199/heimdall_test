import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/uri_extension.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;

/// Temporary result preserving even invalid and unresolved alternatives.
typedef DirectiveBranch = ({
  AstNode branch,
  String? uri,
  String? libraryName,
  String? path,
  HeimdallSourceFile? file,
  DirectiveBranchKind kind,
});

/// Imported target projection; branch identity is preserved independently.
typedef ImportedDirectiveTarget = ({AstNode branch, String uri, String path, HeimdallSourceFile file});

/// Per-operation result, never attached to project models.
typedef DirectiveResolution = ({
  Directive node,
  HeimdallSourceFile file,
  String originPath,
  String? targetUri,
  String? targetPath,
  HeimdallSourceFile? targetFile,
  List<DirectiveBranch> branches,
  List<String> targetPaths,
  List<HeimdallSourceFile> targetFiles,
  List<ImportedDirectiveTarget> resolvedTargets,
});

/// A declaration dependency retains the route used for this evaluation only.
typedef DeclarationDependency = ({Directive directive, HeimdallDeclaration target, String targetUri});

/// Resolves local directive paths using imported inputs without filesystem reads.
final class DependencyProcessor {
  /// Creates a stateless processor.
  const DependencyProcessor();

  /// Calculates every written branch anew against this snapshot.
  DirectiveResolution resolve(HeimdallProject project, Directive directive) {
    final source = sourceOfDirective(project, directive);
    final branches = _resolveBranches(project, source, directive).toList();
    final targetPaths = <String>{};
    final targetFiles = <HeimdallSourceFile>{};
    final resolvedTargets = <ImportedDirectiveTarget>[];

    for (final branch in branches) {
      final path = branch.path;
      final file = branch.file;
      final uri = branch.uri;

      if (path != null) {
        targetPaths.add(path);
      }

      if (file != null) {
        targetFiles.add(file);
      }

      if (path != null && file != null && uri != null) {
        resolvedTargets.add((branch: branch.branch, uri: uri, path: path, file: file));
      }
    }

    final primary = branches.firstOrNull;

    return (
      node: directive,
      file: source,
      originPath: source.absolutePath,
      targetUri: primary?.uri ?? primary?.libraryName,
      targetPath: primary?.path,
      targetFile: primary?.file,
      branches: List.unmodifiable(branches),
      targetPaths: List.unmodifiable(targetPaths),
      targetFiles: List.unmodifiable(targetFiles),
      resolvedTargets: List.unmodifiable(resolvedTargets),
    );
  }

  /// Validates ownership without resolving any of the directive's URI branches.
  @internal
  HeimdallSourceFile sourceOfDirective(HeimdallProject project, Directive directive) {
    final source = project.referenceSources.sourceOf(directive);

    if (source == null || !identical(directive.parent, source.unit)) {
      throw StateError('Directive does not belong to this project.');
    }

    final localSource = project.referenceSources.localSourceAtPath(source.absolutePath);

    if (!identical(localSource, source)) {
      throw StateError('Directive does not belong to this project.');
    }

    return source;
  }

  Iterable<DirectiveBranch> _resolveBranches(
    HeimdallProject project,
    HeimdallSourceFile source,
    Directive directive,
  ) sync* {
    if (directive is UriBasedDirective) {
      yield _resolveBranch(project, source, directive, directive.uri.stringValue);

      if (directive is NamespaceDirective) {
        for (final configuration in directive.configurations) {
          yield _resolveBranch(project, source, configuration, configuration.uri.stringValue);
        }
      }

      return;
    }

    if (directive is PartOfDirective) {
      final libraryName = directive.uri == null ? directive.libraryName?.toSource() : null;
      yield _resolveBranch(project, source, directive, directive.uri?.stringValue, libraryName: libraryName);
    }
  }

  DirectiveBranch _resolveBranch(
    HeimdallProject project,
    HeimdallSourceFile source,
    AstNode branch,
    String? uri, {
    String? libraryName,
  }) {
    final parsed = _parseSourceUri(uri);
    final path = parsed == null ? null : _resolvePath(source, parsed.uri, parsed.segments);
    final file = path == null ? null : project.unitAtPath(path);
    final kind = _branchKind(
      libraryName: libraryName,
      path: path,
      file: file,
      uri: parsed?.uri,
    );

    return (
      branch: branch,
      uri: uri,
      libraryName: libraryName,
      path: path,
      file: file,
      kind: kind,
    );
  }

  DirectiveBranchKind _branchKind({
    required String? libraryName,
    required String? path,
    required HeimdallSourceFile? file,
    required Uri? uri,
  }) {
    if (libraryName != null) {
      return DirectiveBranchKind.namedPartOf;
    }

    if (file != null) {
      return DirectiveBranchKind.importedLocal;
    }

    if (path != null) {
      return DirectiveBranchKind.outsideSnapshot;
    }

    if (uri != null && uri.hasScheme) {
      return DirectiveBranchKind.external;
    }

    return DirectiveBranchKind.invalid;
  }

  /// Calculates a lexical local destination, without proving file existence.
  String? resolveLocalUri(HeimdallSourceFile source, String? value) {
    final parsed = _parseSourceUri(value);

    return parsed == null ? null : _resolvePath(source, parsed.uri, parsed.segments);
  }

  ({Uri uri, List<String> segments})? _parseSourceUri(String? value) {
    if (value == null || value.isEmpty || value.contains(r'\')) {
      return null;
    }

    final uri = Uri.tryParse(value);
    final segments = uri?.sourcePathSegments;

    if (uri == null || segments == null) {
      return null;
    }

    return (uri: uri, segments: segments);
  }

  String? _resolvePath(HeimdallSourceFile source, Uri uri, List<String> segments) {
    if (uri.scheme == 'package') {
      if (segments.first != source.package.name) {
        return null;
      }

      if (!source.package.rootPath.startsWith(r'\\') && _isPlainPath(uri.path)) {
        return p.normalize(p.joinAll([source.package.rootPath, 'lib', ...segments.skip(1)]));
      }

      return _localPath(Uri.directory(source.package.rootPath), Uri(pathSegments: ['lib', ...segments.skip(1)]));
    }

    if (uri.hasScheme) {
      return null;
    }

    if (!source.absolutePath.startsWith(r'\\') && _isPlainPath(uri.path)) {
      return p.normalize(p.join(p.dirname(source.absolutePath), uri.path));
    }

    return _localPath(source.uri, uri);
  }

  // Ordinary relative paths need no file-URI round trip. Keep URI resolution
  // for escapes, parent traversal and platform-sensitive path characters.
  bool _isPlainPath(String path) {
    return !path.contains('%') &&
        !path.contains('..') &&
        !path.contains(':') &&
        !path.contains('*') &&
        !path.contains('"') &&
        !path.contains('<') &&
        !path.contains('>') &&
        !path.contains('|');
  }

  String? _localPath(Uri base, Uri target) {
    try {
      return p.normalize(base.resolveUri(target).toFilePath());
    }
    // Uri.toFilePath can reject platform-invalid paths; retain an unresolved branch.
    // ignore: avoid_catching_errors
    on UnsupportedError {
      return null;
    }
  }
}
