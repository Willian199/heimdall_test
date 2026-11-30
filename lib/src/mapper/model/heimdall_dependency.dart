import 'package:heimdall_test/heimdall_test.dart';

/// One declaration dependency, preserving its directive, target and URI branch.
typedef DeclarationDependency = ({Directive directive, HeimdallDeclaration target, String targetUri});

/// Dependency metadata and resolution owned by one imported project snapshot.
final class HeimdallDependency {
  /// Creates immutable metadata retaining the original directive and file.
  ///
  /// [node] is declared in [file]. [targetPath] is the resolved primary URI's
  /// local path, even when the file was not imported; [targetFile] is non-null
  /// only when that primary target exists in the project's source snapshot.
  ///
  /// [targetPaths] and [targetFiles] cover primary and conditional URI branches.
  /// [resolvedTargets] preserves each imported branch's URI/path/file association.
  /// The project computes these results; this constructor copies the supplied
  /// lists into unmodifiable lists without resolving or reading additional files.
  HeimdallDependency({
    required this.node,
    required this.file,
    required this.targetPath,
    required this.targetFile,
    required List<String> targetPaths,
    required List<HeimdallSourceFile> targetFiles,
    required List<HeimdallDependencyTarget> resolvedTargets,
  }) : targetPaths = List.unmodifiable(targetPaths),
       targetFiles = List.unmodifiable(targetFiles),
       resolvedTargets = List.unmodifiable(resolvedTargets);

  /// Original analyzer directive.
  final Directive node;

  /// Imported file owning the directive.
  final HeimdallSourceFile file;

  /// Absolute path of the directive's source file.
  String get originPath => file.absolutePath;

  /// Primary textual URI, or library name for a named part-of directive.
  String? get targetUri => node.targetUri;

  /// Primary and conditional textual URIs.
  List<String> get targetUris => node.targetUris;

  /// Conditional textual URIs.
  List<String> get conditionalTargetUris => node.conditionalTargetUris;

  /// One-based source line.
  int get line => file.lineInfo.getLocation(node.offset).lineNumber;

  /// Local path of the primary URI, including targets outside the source set.
  final String? targetPath;

  /// Imported primary target, when present in this snapshot.
  final HeimdallSourceFile? targetFile;

  /// Distinct local paths from all URI branches.
  final List<String> targetPaths;

  /// Distinct imported files from all URI branches.
  final List<HeimdallSourceFile> targetFiles;

  /// Imported URI branches preserving their URI, path and target file.
  final List<HeimdallDependencyTarget> resolvedTargets;
}

/// Syntax queries available on any analyzer directive without imported context.
extension HeimdallDependencySyntax on Directive {
  /// Primary URI or the name of a named part-of library.
  String? get targetUri => _targetUriOf(this);

  /// Primary URI followed by every conditional branch.
  List<String> get targetUris => List.unmodifiable(_targetUrisOf(this));

  /// Conditional URI branches excluding the primary URI.
  List<String> get conditionalTargetUris => List.unmodifiable(_conditionalTargetUrisOf(this));

  /// One-based source line in this directive's compilation unit.
  int get line => (root as CompilationUnit).lineInfo.getLocation(offset).lineNumber;
}

/// One resolved URI branch of an import, export, or part directive.
final class HeimdallDependencyTarget {
  /// Creates an association between the source [uri], resolved [path], and [file].
  /// [uri] identifies one primary or conditional branch; [path] is absolute and
  /// [file] is the imported target from the same project snapshot.
  const HeimdallDependencyTarget({
    required this.uri,
    required this.path,
    required this.file,
  });

  /// URI text declared in source code.
  final String uri;

  /// Absolute path resolved from [uri].
  final String path;

  /// Imported target file.
  final HeimdallSourceFile file;
}

String? _targetUriOf(Directive directive) {
  if (directive is UriBasedDirective) {
    return directive.uri.stringValue;
  }
  if (directive is PartOfDirective) {
    return directive.uri?.stringValue ?? directive.libraryName?.toSource();
  }
  return null;
}

List<String> _targetUrisOf(Directive directive) {
  return [
    ?_targetUriOf(directive),
    ..._conditionalTargetUrisOf(directive),
  ];
}

List<String> _conditionalTargetUrisOf(Directive directive) {
  if (directive is! NamespaceDirective) {
    return const [];
  }
  return [
    for (final configuration in directive.configurations) ?configuration.uri.stringValue,
  ];
}
