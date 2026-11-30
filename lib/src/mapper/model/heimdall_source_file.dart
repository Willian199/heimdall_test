import 'package:analyzer/source/line_info.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';

/// Dart source file imported by Heimdall.
///
/// Stores the file path, loaded source text, top-level declarations, dependency
/// directives, and parse errors reported by the analyzer.
///
/// Example:
/// ```dart
/// final file = project.fileByRelativePath('lib/main.dart');
/// print(file?.declarations.length);
/// ```
final class HeimdallSourceFile {
  /// Creates a source snapshot without reading or parsing a file.
  ///
  /// [absolutePath] is the normalized filesystem path; [relativePath] is relative
  /// to the importer's scan root. [content] is the source used to create the
  /// analyzer nodes in [directives] and [declarations]. [dependencies] contains
  /// the import, export, part and part-of directives relevant to project queries.
  /// [parseErrors] contains syntax diagnostics from that same parse.
  ///
  /// Supply [unit] to retain the complete AST and [lineInfo] to reuse the parser's
  /// source map. Otherwise line information is derived lazily from [content].
  /// [classMembers] optionally supplies a precomputed member list; when omitted,
  /// members are collected lazily from the file's type declarations.
  ///
  /// [isResolved] means a caller supplied a semantically resolved [unit]; it
  /// defaults to false and requires a non-null unit when true. Optional
  /// [analysisDiagnostics] belong to that resolver, not the default parser.
  /// Input lists are copied into unmodifiable lists; the AST nodes are shared.
  /// [package] records this file's own package when scanning multiple packages.
  HeimdallSourceFile({
    required this.absolutePath,
    required this.relativePath,
    required this.content,
    required List<Directive> directives,
    required List<CompilationUnitMember> declarations,
    required List<Directive> dependencies,
    required List<HeimdallParseError> parseErrors,
    this.unit,
    this.isResolved = false,
    this.package,
    List<HeimdallAnalysisDiagnostic> analysisDiagnostics = const [],
    List<ClassMember>? classMembers,
    LineInfo? lineInfo,
  }) : assert(!isResolved || unit != null, 'A resolved file must have a compilation unit.'),
       directives = List.unmodifiable(directives),
       declarations = List.unmodifiable(declarations),
       dependencies = List.unmodifiable(dependencies),
       parseErrors = List.unmodifiable(parseErrors),
       analysisDiagnostics = List.unmodifiable(analysisDiagnostics),
       _classMembers = classMembers == null ? null : List.unmodifiable(classMembers),
       _lineInfo = lineInfo;

  /// Absolute file path.
  final String absolutePath;

  /// Path relative to the imported root.
  final String relativePath;

  /// Package owning this file, including when a scan contains nested packages.
  /// Manual snapshots may omit it and use their project's package metadata.
  final HeimdallPackage? package;

  /// Source text loaded by `HeimdallFileImporter`.
  final String content;

  /// Cached expressions in all declarations, including defaults and annotations.
  late final List<Expression> expressions = _executableAstIndex.expressions;

  late final ExecutableAstIndex _executableAstIndex = ExecutableAstIndex(declarations);

  /// Local guards and writes derived once from the cached expression snapshot.
  @internal
  late final FlowPromotionIndex flowPromotions = FlowPromotionIndex(expressions);

  /// Cached expressions belonging to one top-level declaration of this file.
  ///
  /// Reuses the same AST traversal as [expressions], including nested closures,
  /// defaults, and metadata. [declaration] must be one of the original nodes in
  /// [declarations]; another file's node or a nested node returns an empty list.
  /// Results are cached and unmodifiable.
  List<Expression> expressionsInDeclaration(CompilationUnitMember declaration) => _executableAstIndex.expressionsFor(declaration);

  /// Parsed compilation unit. Callers that supply a resolved unit must also
  /// set [isResolved] to `true`.
  ///
  /// Nullable for compatibility with manually constructed models.
  final CompilationUnit? unit;

  /// Whether [unit] has semantic resolution. The default importer only parses
  /// source and therefore leaves this `false`.
  final bool isResolved;

  final LineInfo? _lineInfo;

  final List<ClassMember>? _classMembers;

  /// Top-level directives declared in this file.
  final List<Directive> directives;

  /// Source line information produced by the analyzer.
  late final LineInfo lineInfo = _lineInfo ?? LineInfo.fromContent(content);

  /// Library directive declared in this file, when present.
  late final LibraryDirective? libraryDirective = directives.whereType<LibraryDirective>().firstOrNull;

  /// Import directives declared in this file.
  late final List<ImportDirective> importDirectives = List.unmodifiable(directives.whereType<ImportDirective>());

  /// Export directives declared in this file.
  late final List<ExportDirective> exportDirectives = List.unmodifiable(directives.whereType<ExportDirective>());

  /// Part directives declared in this file.
  late final List<PartDirective> partDirectives = List.unmodifiable(directives.whereType<PartDirective>());

  /// Part-of directives declared in this file.
  late final List<PartOfDirective> partOfDirectives = List.unmodifiable(directives.whereType<PartOfDirective>());

  /// Directives that can expose type declarations to this file.
  late final List<Directive> typeReferenceDirectives = List.unmodifiable([
    ...importDirectives,
    ...exportDirectives,
    ...partDirectives,
  ]);

  /// Imports using a `dart:` URI.
  late final List<ImportDirective> dartImports = List.unmodifiable(importDirectives.where((value) => value.hasDartUri));

  /// Imports using a `package:` URI.
  late final List<ImportDirective> packageImports = List.unmodifiable(importDirectives.where((value) => value.hasPackageUri));

  /// Imports using a relative file URI.
  late final List<ImportDirective> relativeImports = List.unmodifiable(importDirectives.where((value) => value.hasRelativeUri));

  /// Relative imports that go to a parent directory.
  late final List<ImportDirective> relativeUpwardImports = List.unmodifiable(relativeImports.where((value) => value.hasUpwardRelativeUri));

  /// Relative imports that stay in the current directory.
  late final List<ImportDirective> relativeSameDirectoryImports = List.unmodifiable(
    relativeImports.where((value) => value.hasSameDirectoryRelativeUri),
  );

  /// Imports resolved to an imported local file.
  ///
  /// [project] supplies this snapshot's URI resolution. A directive qualifies
  /// when any primary or conditional branch resolves to an imported file. The
  /// unmodifiable result can overlap [unresolvedLocalImports] and [externalImports].
  List<ImportDirective> resolvedImports(HeimdallProject project) =>
      List.unmodifiable(importDirectives.where((directive) => project.dependencyOf(directive).targetFiles.isNotEmpty));

  /// Relative or package imports that were not resolved to an imported file.
  ///
  /// [project] supplies the source set and package identity. Any unresolved local
  /// branch is sufficient, even when another branch resolves successfully.
  /// SDK imports are excluded. The returned list is unmodifiable.
  List<ImportDirective> unresolvedLocalImports(HeimdallProject project) =>
      List.unmodifiable(importDirectives.where((directive) => directive.isUnresolvedLocalDirective(project)));

  /// Imports that point outside the imported source set.
  ///
  /// [project] supplies resolved targets. Any branch without an imported target
  /// qualifies, including SDK and external package URIs. A directive may also
  /// appear in [resolvedImports]. The returned list is unmodifiable.
  List<ImportDirective> externalImports(HeimdallProject project) => List.unmodifiable(
    importDirectives.where(
      (directive) => directive.targetUris.any((uri) => !project.dependencyOf(directive).resolvedTargets.any((target) => target.uri == uri)),
    ),
  );

  /// Imports with `deferred` loading.
  late final List<ImportDirective> deferredImports = List.unmodifiable(importDirectives.where((directive) => directive.deferredKeyword != null));

  /// Imports that declare a prefix with `as`.
  late final List<ImportDirective> prefixedImports = List.unmodifiable(importDirectives.where((directive) => directive.prefix != null));

  /// Imports with `show` or `hide` combinators.
  late final List<ImportDirective> combinatorImports = List.unmodifiable(importDirectives.where((directive) => directive.combinators.isNotEmpty));

  /// Exports using a `dart:` URI.
  late final List<ExportDirective> dartExports = List.unmodifiable(exportDirectives.where((value) => value.hasDartUri));

  /// Exports using a `package:` URI.
  late final List<ExportDirective> packageExports = List.unmodifiable(exportDirectives.where((value) => value.hasPackageUri));

  /// Exports using a relative file URI.
  late final List<ExportDirective> relativeExports = List.unmodifiable(exportDirectives.where((value) => value.hasRelativeUri));

  /// Exports resolved to an imported local file.
  ///
  /// Uses [project]'s resolved targets and includes directives with at least one
  /// imported URI branch. Returns an unmodifiable list.
  List<ExportDirective> resolvedExports(HeimdallProject project) =>
      List.unmodifiable(exportDirectives.where((directive) => project.dependencyOf(directive).targetFiles.isNotEmpty));

  /// Relative or package exports that were not resolved to an imported file.
  ///
  /// Uses [project]'s source set. Includes a directive if any local URI branch is
  /// unresolved, even when another resolves. Returns an unmodifiable list.
  List<ExportDirective> unresolvedLocalExports(HeimdallProject project) =>
      List.unmodifiable(exportDirectives.where((directive) => directive.isUnresolvedLocalDirective(project)));

  /// Exports that point outside the imported source set.
  ///
  /// Uses [project]'s resolved targets. Includes a directive if any URI branch
  /// lacks an imported target; this can overlap [resolvedExports]. Returns an
  /// unmodifiable list.
  List<ExportDirective> externalExports(HeimdallProject project) => List.unmodifiable(
    exportDirectives.where(
      (directive) => directive.targetUris.any((uri) => !project.dependencyOf(directive).resolvedTargets.any((target) => target.uri == uri)),
    ),
  );

  /// Exports with `show` or `hide` combinators.
  late final List<ExportDirective> combinatorExports = List.unmodifiable(exportDirectives.where((directive) => directive.combinators.isNotEmpty));

  /// Part directives resolved to imported part files.
  ///
  /// [project] supplies the imported source set. Files outside that snapshot are
  /// excluded even if their URI has a local path. Returns an unmodifiable list.
  List<PartDirective> resolvedParts(HeimdallProject project) =>
      List.unmodifiable(partDirectives.where((directive) => project.dependencyOf(directive).targetFiles.isNotEmpty));

  /// Part directives not resolved to imported part files.
  ///
  /// [project] supplies the imported source set. Returns an unmodifiable list
  /// of directives whose target is unavailable in that snapshot.
  List<PartDirective> unresolvedParts(HeimdallProject project) =>
      List.unmodifiable(partDirectives.where((directive) => project.dependencyOf(directive).targetFiles.isEmpty));

  /// URI branches from the cached import, export, part and part-of collections.
  ///
  /// Syntax and relative destinations are computed once per source file, without
  /// filesystem access. Named part-of directives do not contain a URI.
  late final List<HeimdallSourceUri> sourceUris = List.unmodifiable(
    ([
      ...importDirectives,
      ...exportDirectives,
      ...partDirectives,
      ...partOfDirectives.where((directive) => directive.uri != null),
    ]..sort((a, b) => a.offset.compareTo(b.offset))).expand(
      (directive) => directive.targetUris.map((target) => HeimdallSourceUri._(directive, target, absolutePath)),
    ),
  );

  /// Top-level declarations declared in this file.
  final List<CompilationUnitMember> declarations;

  /// Public top-level declarations.
  late final List<CompilationUnitMember> publicDeclarations = List.unmodifiable(
    declarations.where((declaration) => declaration.isPublic),
  );

  /// Private top-level declarations.
  late final List<CompilationUnitMember> privateDeclarations = List.unmodifiable(
    declarations.where((declaration) => declaration.isPrivate),
  );

  /// Top-level declarations that represent Dart types.
  late final List<CompilationUnitMember> typeDeclarations = List.unmodifiable(
    declarations.where((declaration) => declaration.isTypeDeclaration),
  );

  /// Public type declarations.
  late final List<CompilationUnitMember> publicTypeDeclarations = List.unmodifiable(
    typeDeclarations.where((declaration) => declaration.isPublic),
  );

  /// Private type declarations.
  late final List<CompilationUnitMember> privateTypeDeclarations = List.unmodifiable(
    typeDeclarations.where((declaration) => declaration.isPrivate),
  );

  /// Classes and named mixin applications ([ClassTypeAlias]) in this file.
  /// Use `whereType<ClassDeclaration>()` when only class bodies are needed.
  late final List<CompilationUnitMember> classDeclarations = List.unmodifiable(
    declarations.where((node) => node is ClassDeclaration || node is ClassTypeAlias),
  );

  /// Public class declarations in this file.
  late final List<CompilationUnitMember> publicClassDeclarations = List.unmodifiable(classDeclarations.where((declaration) => declaration.isPublic));

  /// Private class declarations in this file.
  late final List<CompilationUnitMember> privateClassDeclarations = List.unmodifiable(
    classDeclarations.where((declaration) => declaration.isPrivate),
  );

  /// Abstract class declarations in this file.
  late final List<CompilationUnitMember> abstractClasses = List.unmodifiable(classDeclarations.where((declaration) => declaration.isAbstract));

  /// Sealed class declarations in this file.
  late final List<CompilationUnitMember> sealedClasses = List.unmodifiable(classDeclarations.where((declaration) => declaration.isSealed));

  /// Base class declarations in this file.
  late final List<CompilationUnitMember> baseClasses = List.unmodifiable(classDeclarations.where((declaration) => declaration.isBase));

  /// Interface class declarations in this file.
  late final List<CompilationUnitMember> interfaceClasses = List.unmodifiable(classDeclarations.where((declaration) => declaration.isInterface));

  /// Final class declarations in this file.
  late final List<CompilationUnitMember> finalClasses = List.unmodifiable(classDeclarations.where((declaration) => declaration.isFinal));

  /// Mixin declarations in this file.
  late final List<MixinDeclaration> mixinDeclarations = List.unmodifiable(declarations.whereType<MixinDeclaration>());

  /// Public mixin declarations in this file.
  late final List<MixinDeclaration> publicMixinDeclarations = List.unmodifiable(mixinDeclarations.where((declaration) => declaration.isPublic));

  /// Private mixin declarations in this file.
  late final List<MixinDeclaration> privateMixinDeclarations = List.unmodifiable(mixinDeclarations.where((declaration) => declaration.isPrivate));

  /// Enum declarations in this file.
  late final List<EnumDeclaration> enumDeclarations = List.unmodifiable(declarations.whereType<EnumDeclaration>());

  /// Public enum declarations in this file.
  late final List<EnumDeclaration> publicEnumDeclarations = List.unmodifiable(enumDeclarations.where((declaration) => declaration.isPublic));

  /// Private enum declarations in this file.
  late final List<EnumDeclaration> privateEnumDeclarations = List.unmodifiable(enumDeclarations.where((declaration) => declaration.isPrivate));

  /// Extension declarations in this file.
  late final List<ExtensionDeclaration> extensionDeclarations = List.unmodifiable(declarations.whereType<ExtensionDeclaration>());

  /// Public named extension declarations in this file.
  late final List<ExtensionDeclaration> publicExtensionDeclarations = List.unmodifiable(
    extensionDeclarations.where((declaration) => declaration.isPublic),
  );

  /// Private named extension declarations in this file.
  late final List<ExtensionDeclaration> privateExtensionDeclarations = List.unmodifiable(
    extensionDeclarations.where((declaration) => declaration.isPrivate),
  );

  /// Extension type declarations in this file.
  late final List<ExtensionTypeDeclaration> extensionTypeDeclarations = List.unmodifiable(declarations.whereType<ExtensionTypeDeclaration>());

  /// Public extension type declarations in this file.
  late final List<ExtensionTypeDeclaration> publicExtensionTypeDeclarations = List.unmodifiable(
    extensionTypeDeclarations.where((declaration) => declaration.isPublic),
  );

  /// Private extension type declarations in this file.
  late final List<ExtensionTypeDeclaration> privateExtensionTypeDeclarations = List.unmodifiable(
    extensionTypeDeclarations.where((declaration) => declaration.isPrivate),
  );

  /// Type aliases declared in this file.
  late final List<TypeAlias> typeAliases = List.unmodifiable(declarations.whereType<TypeAlias>());

  /// Public type aliases declared in this file.
  late final List<TypeAlias> publicTypeAliases = List.unmodifiable(typeAliases.where((declaration) => declaration.isPublic));

  /// Private type aliases declared in this file.
  late final List<TypeAlias> privateTypeAliases = List.unmodifiable(typeAliases.where((declaration) => declaration.isPrivate));

  /// Top-level functions declared in this file.
  late final List<FunctionDeclaration> topLevelFunctions = List.unmodifiable(declarations.whereType<FunctionDeclaration>());

  /// Public top-level functions declared in this file.
  late final List<FunctionDeclaration> publicTopLevelFunctions = List.unmodifiable(topLevelFunctions.where((declaration) => declaration.isPublic));

  /// Private top-level functions declared in this file.
  late final List<FunctionDeclaration> privateTopLevelFunctions = List.unmodifiable(topLevelFunctions.where((declaration) => declaration.isPrivate));

  /// Top-level variables declared in this file.
  late final List<TopLevelVariableDeclaration> topLevelVariables = List.unmodifiable(declarations.whereType<TopLevelVariableDeclaration>());

  /// Cached names of top-level functions, accessors, and individual variables.
  late final Set<String> topLevelValueNames = Set.unmodifiable({
    for (final function in topLevelFunctions) function.name.lexeme,
    for (final declaration in topLevelVariables)
      for (final variable in declaration.variables.variables) variable.name.lexeme,
  });

  /// Individual public top-level variables declared in this file.
  late final List<VariableDeclaration> publicTopLevelVariableDeclarations = List.unmodifiable([
    for (final declaration in topLevelVariables) ...declaration.variables.variables.where((value) => value.isPublicDeclaration),
  ]);

  /// Individual private top-level variables declared in this file.
  late final List<VariableDeclaration> privateTopLevelVariableDeclarations = List.unmodifiable([
    for (final declaration in topLevelVariables) ...declaration.variables.variables.where((value) => value.isPrivateDeclaration),
  ]);

  /// Top-level declarations that have annotations.
  late final List<CompilationUnitMember> annotatedDeclarations = List.unmodifiable(
    declarations.where((declaration) => declaration.metadata.isNotEmpty),
  );

  /// Type declarations that have annotations.
  late final List<CompilationUnitMember> annotatedTypeDeclarations = List.unmodifiable(
    typeDeclarations.where((declaration) => declaration.metadata.isNotEmpty),
  );

  /// Class members declared by every type in this file.
  late final List<ClassMember> classMembers = List.unmodifiable(
    _classMembers ??
        [
          for (final declaration in typeDeclarations) ...declaration.members,
        ],
  );

  /// Public class members declared by every type in this file.
  late final List<ClassMember> publicClassMembers = List.unmodifiable(
    classMembers.where((member) => member.isPublic),
  );

  /// Private class members declared by every type in this file.
  late final List<ClassMember> privateClassMembers = List.unmodifiable(classMembers.where((member) => member.isPrivate));

  /// Method declarations in this file.
  late final List<MethodDeclaration> methods = List.unmodifiable(classMembers.whereType<MethodDeclaration>());

  /// Public method declarations in this file.
  late final List<MethodDeclaration> publicMethods = List.unmodifiable(methods.where((method) => !method.name.lexeme.startsWith('_')));

  /// Private method declarations in this file.
  late final List<MethodDeclaration> privateMethods = List.unmodifiable(methods.where((method) => method.name.lexeme.startsWith('_')));

  /// Static method declarations in this file.
  late final List<MethodDeclaration> staticMethods = List.unmodifiable(methods.where((method) => method.isStatic));

  /// Instance method declarations in this file.
  late final List<MethodDeclaration> instanceMethods = List.unmodifiable(methods.where((method) => !method.isStatic));

  /// Field declarations in this file.
  late final List<FieldDeclaration> fields = List.unmodifiable(classMembers.whereType<FieldDeclaration>());

  /// Public field declarations in this file.
  ///
  /// For multi-variable declarations, prefer [publicFieldVariables] and
  /// [privateFieldVariables] when a rule needs per-field visibility.
  late final List<FieldDeclaration> publicFields = List.unmodifiable(
    fields.where((field) => field.fields.variables.any((value) => value.isPublicDeclaration)),
  );

  /// Private field declarations in this file.
  ///
  /// A declaration with both public and private variables appears in both
  /// [publicFields] and [privateFields]. Use [publicFieldVariables] and
  /// [privateFieldVariables] for exact per-field checks.
  late final List<FieldDeclaration> privateFields = List.unmodifiable(
    fields.where((field) => field.fields.variables.any((value) => value.isPrivateDeclaration)),
  );

  /// Individual public field variables in this file.
  late final List<VariableDeclaration> publicFieldVariables = List.unmodifiable([
    for (final field in fields) ...field.fields.variables.where((value) => value.isPublicDeclaration),
  ]);

  /// Individual private field variables in this file.
  late final List<VariableDeclaration> privateFieldVariables = List.unmodifiable([
    for (final field in fields) ...field.fields.variables.where((value) => value.isPrivateDeclaration),
  ]);

  /// Static field declarations in this file.
  late final List<FieldDeclaration> staticFields = List.unmodifiable(
    fields.where((field) => field.isStatic),
  );

  /// Instance field declarations in this file.
  late final List<FieldDeclaration> instanceFields = List.unmodifiable(fields.where((field) => !field.isStatic));

  /// Field declarations marked as `final`.
  late final List<FieldDeclaration> finalFields = List.unmodifiable(fields.where((field) => field.fields.isFinal));

  /// Field declarations that are mutable.
  late final List<FieldDeclaration> mutableFields = List.unmodifiable(fields.where((field) => !field.fields.isFinal && !field.fields.isConst));

  /// Field declarations marked as `const`.
  late final List<FieldDeclaration> constFields = List.unmodifiable(fields.where((field) => field.fields.isConst));

  /// Constructor declarations in this file.
  late final List<ConstructorDeclaration> constructors = List.unmodifiable(classMembers.whereType<ConstructorDeclaration>());

  /// Executable class members in this file.
  late final List<ClassMember> codeUnits = List.unmodifiable([
    ...methods,
    ...constructors,
  ]);

  /// Public constructor declarations in this file.
  late final List<ConstructorDeclaration> publicConstructors = List.unmodifiable(constructors.where((value) => value.isPublicConstructor));

  /// Private constructor declarations in this file.
  late final List<ConstructorDeclaration> privateConstructors = List.unmodifiable(constructors.where((value) => value.isPrivateConstructor));

  /// Const constructor declarations in this file.
  late final List<ConstructorDeclaration> constConstructors = List.unmodifiable(
    constructors.where((constructor) => constructor.constKeyword != null),
  );

  /// Factory constructor declarations in this file.
  late final List<ConstructorDeclaration> factoryConstructors = List.unmodifiable(
    constructors.where((constructor) => constructor.factoryKeyword != null),
  );

  /// Class members that have annotations.
  late final List<ClassMember> annotatedMembers = List.unmodifiable(classMembers.where((member) => member.metadata.isNotEmpty));

  /// Directives that represent relationships with other files or libraries.
  final List<Directive> dependencies;

  /// Dependency directives resolved to imported local files.
  ///
  /// Uses [project]'s resolution of [dependencies]. At least one URI branch must
  /// target an imported file. The result is unmodifiable and includes resolved
  /// part-of directives, which describe ownership rather than reverse imports.
  List<Directive> resolvedDependencies(HeimdallProject project) =>
      List.unmodifiable(dependencies.where((directive) => project.dependencyOf(directive).targetFiles.isNotEmpty));

  /// Parse errors, when the analyzer reported any.
  final List<HeimdallParseError> parseErrors;

  /// Non-syntactic diagnostics supplied by a semantic resolver. The default
  /// importer does not populate this list.
  final List<HeimdallAnalysisDiagnostic> analysisDiagnostics;

  /// `true` when the analyzer reported parse errors.
  bool get hasErrors => parseErrors.isNotEmpty;

  /// Returns the one-based line and column for [offset] inside this file.
  ///
  /// [offset] is a zero-based source offset, clamped to `0..content.length`.
  /// Unlike URI resolution queries, this only needs the source snapshot.
  CharacterLocation sourceLocationAt(int offset) {
    return lineInfo.getLocation(offset.clamp(0, content.length));
  }
}

/// Cached URI branch of a source-file directive, including inactive alternatives.
final class HeimdallSourceUri {
  HeimdallSourceUri._(this.directive, this.target, String originPath) : uri = Uri.tryParse(target) {
    final parsed = uri;
    isValid =
        !target.contains(r'\') &&
        parsed != null &&
        (!parsed.hasScheme || parsed.scheme == 'dart' || parsed.scheme == 'package') &&
        !parsed.hasQuery &&
        !parsed.hasFragment &&
        !parsed.hasAuthority &&
        parsed.path.isNotEmpty &&
        !parsed.path.startsWith('/') &&
        (parsed.scheme != 'package' ||
            (parsed.pathSegments.length > 1 &&
                parsed.pathSegments.every(
                  (segment) => segment.isNotEmpty && segment != '.' && segment != '..' && !segment.contains('/') && !segment.contains(r'\'),
                )));
    relativeDestination = isValid && !parsed!.hasScheme ? Uri.file(originPath).resolveUri(parsed) : null;
  }

  /// Directive declaring this URI.
  final Directive directive;

  /// Original URI text, preserving the offending conditional alternative.
  final String target;

  /// Parsed URI, or null for malformed input.
  final Uri? uri;

  /// Whether this URI has a supported non-absolute, query-free syntax.
  late final bool isValid;

  /// Lexical destination for a relative URI, even outside the imported file set.
  /// This does not indicate whether the destination exists.
  late final Uri? relativeDestination;

  /// Whether the URI belongs to a part or part-of directive.
  bool get isPart => directive is PartDirective || directive is PartOfDirective;
}

/// Parse diagnostic captured while importing a Dart file.
final class HeimdallParseError {
  /// Creates a parse error with a message and source location.
  const HeimdallParseError({
    required this.message,
    required this.line,
    required this.column,
  });

  /// Diagnostic message produced by the analyzer.
  final String message;

  /// One-based line number.
  final int line;

  /// One-based column number.
  final int column;

  @override
  String toString() => '$line:$column: $message';
}

/// Semantic diagnostic captured while resolving a Dart file.
final class HeimdallAnalysisDiagnostic {
  /// Creates a materialized analyzer diagnostic.
  const HeimdallAnalysisDiagnostic({
    required this.code,
    required this.message,
    required this.severity,
    required this.type,
    required this.line,
    required this.column,
  });

  /// Analyzer diagnostic code.
  final String code;

  /// Diagnostic message produced by the analyzer.
  final String message;

  /// Analyzer severity, such as `ERROR` or `WARNING`.
  final String severity;

  /// Analyzer diagnostic category.
  final String type;

  /// One-based line number.
  final int line;

  /// One-based column number.
  final int column;

  @override
  String toString() => '$line:$column [$severity/$code]: $message';
}
