import 'dart:collection';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;

/// Imported view of a Dart project or source subtree.
///
/// A project groups the [files] read by [HeimdallFileImporter], exposes
/// shortcuts for declarations and dependencies, and resolves local directives to
/// their target files when possible.
///
/// Example:
/// ```dart
/// final project = const HeimdallFileImporter().importPath();
///
/// for (final declaration in project.declarationsInPath('feature/**')) {
///   print('${declaration.name} in ${declaration.relativePath}');
/// }
/// ```
final class HeimdallProject {
  /// Creates a snapshot from the already parsed [files].
  ///
  /// [rootPath] is the absolute scan root used for relative file paths.
  /// [packageRootPath] is the directory containing `pubspec.yaml`; it defaults
  /// to [rootPath] and determines resolution of this package's `package:` URIs.
  /// [packageName] is that package's name, or null when no name is available.
  /// [referenceOptions] controls lazy consultation of SDK and package sources.
  ///
  /// Copies [files] into an unmodifiable list. Declaration metadata and local
  /// dependency resolution are built lazily without rereading source files.
  HeimdallProject({
    required this.rootPath,
    required this.packageName,
    required List<HeimdallSourceFile> files,
    String? packageRootPath,
    this.referenceOptions = const ReferenceImportOptions.defaults(),
  }) : packageRootPath = packageRootPath ?? rootPath,
       files = List.unmodifiable(files);

  /// Absolute root path used for the import.
  final String rootPath;

  /// Primary package root. Use [packageOf] for files in nested packages.
  final String packageRootPath;

  /// Cached directory URI for lexical package-boundary checks.
  late final Uri packageRootUri = Uri.directory(packageRootPath);

  /// Primary package name. Nested files retain their own [HeimdallPackage].
  final String? packageName;

  /// Imported Dart source files.
  final List<HeimdallSourceFile> files;

  late final _defaultPackage = HeimdallPackage(rootPath: packageRootPath, name: packageName);

  /// Package owning [file], falling back to project metadata for manual models.
  /// Throws [StateError] when the file belongs to another snapshot.
  HeimdallPackage packageOf(HeimdallSourceFile file) {
    if (!identical(filesByPath[file.absolutePath], file)) {
      throw StateError('Source file does not belong to this HeimdallProject.');
    }
    return file.package ?? _defaultPackage;
  }

  /// Internal namespaces shared by all rules over this imported snapshot.
  @internal
  late final DeclarationNamespaceIndex declarationNamespace = DeclarationNamespaceIndex(this);

  /// Internal library scopes derived from the importer's resolved part targets.
  @internal
  late final LibraryScopeIndex libraryScopes = LibraryScopeIndex(this);

  /// Snapshot-owned state reused by lexical and hierarchy queries.
  /// Pure syntax operations are provided by AST extensions.
  @internal
  late final TypeSyntaxCache typeSyntax = TypeSyntaxCache();

  /// Rule-independent, best-effort static types for this immutable snapshot.
  @internal
  late final StaticTypeResolver staticTypes = StaticTypeResolver(this);

  final _declarationDependencies = <(CompilationUnitMember, bool), List<DeclarationDependency>>{};

  /// Reuses immutable dependency results within this project snapshot.
  ///
  /// [node] must be a top-level declaration imported into this snapshot;
  /// otherwise throws [StateError]. [includeValues] distinguishes type-only
  /// queries from queries that also include top-level values and accessors.
  /// [collect] runs only on a cache miss and is not retained. Its results are
  /// copied into an unmodifiable list; a failed collection is not cached.
  /// Collect structural dependencies without rule-specific constraints, so
  /// later rules over this snapshot can safely reuse the same result.
  @internal
  List<DeclarationDependency> declarationDependenciesFor(
    CompilationUnitMember node, {
    required bool includeValues,
    required List<DeclarationDependency> Function() collect,
  }) {
    declarationOf(node);
    return _declarationDependencies.putIfAbsent((node, includeValues), () => List.unmodifiable(collect()));
  }

  /// External sources permitted for consultation, never validation subjects.
  final ReferenceImportOptions referenceOptions;

  /// SDK and package library queries cached separately from validation sources.
  late final ReferenceLibraryImporter referenceLibraries = ReferenceLibraryImporter(packageRootPath, referenceOptions);

  late final _packageReferences = HashMap<String, ReferenceLibraryImporter>(equals: p.equals, hashCode: p.hash);

  /// Consultation reader using the package configuration of [file].
  @internal
  ReferenceLibraryImporter referenceLibrariesFor(HeimdallSourceFile file) {
    final root = packageOf(file).rootPath;
    if (p.equals(root, packageRootPath)) {
      return referenceLibraries;
    }
    return _packageReferences.putIfAbsent(root, () => ReferenceLibraryImporter(root, referenceOptions));
  }

  /// Shared visibility lookup over project and caller-configured references.
  @internal
  late final ReferenceTypeLookup referenceTypes = ReferenceTypeLookup(this);

  // Reverse lookup only for analyzer queries that return a raw AST node.
  // Selecting declarations and reading their metadata do not use this index.
  late final _declarationsByNode = Map<CompilationUnitMember, HeimdallDeclaration>.identity()
    ..addEntries([
      for (final declaration in declarations) MapEntry(declaration.node, declaration),
    ]);

  /// Returns the canonical declaration object for an imported analyzer [node].
  ///
  /// Repeated calls for [node] return the same object. Throws [StateError] for
  /// nodes outside this snapshot, including SDK/package consultation nodes.
  @internal
  HeimdallDeclaration declarationOf(CompilationUnitMember node) {
    final declaration = _declarationsByNode[node];
    if (declaration == null) {
      throw StateError('CompilationUnitMember does not belong to this HeimdallProject.');
    }
    return declaration;
  }

  final _membersByNode = <(ClassMember, VariableDeclaration?), HeimdallMember>{};

  /// Returns the canonical member associated with this imported snapshot.
  ///
  /// [node] must belong to an imported top-level declaration. Repeated calls
  /// return the same member and reuse its owning declaration and source file.
  /// Throws [StateError] if [node] has no owner in this snapshot.
  HeimdallMember memberOf(ClassMember node, {VariableDeclaration? variable}) {
    if (node is FieldDeclaration) {
      variable ??= node.fields.variables.length == 1
          ? node.fields.variables.single
          : throw ArgumentError('Use membersOf for a multi-variable field, or specify variable.');
      if (!node.fields.variables.contains(variable)) {
        throw ArgumentError('The variable does not belong to this field.');
      }
    } else if (variable != null) {
      throw ArgumentError('Only field members can have an individual variable.');
    }
    return _membersByNode.putIfAbsent((node, variable), () => HeimdallMember(node, declarationOf(node.owner), variable: variable));
  }

  /// Returns one canonical member per field variable, or one executable member.
  /// Syntax collections such as [classMembers] retain the original AST nodes.
  Iterable<HeimdallMember> membersOf(ClassMember node) sync* {
    if (node is FieldDeclaration) {
      for (final variable in node.fields.variables) {
        yield memberOf(node, variable: variable);
      }
    } else {
      yield memberOf(node);
    }
  }

  /// Imported files indexed by absolute path.
  late final Map<String, HeimdallSourceFile> filesByPath = UnmodifiableMapView(
    HashMap<String, HeimdallSourceFile>(equals: p.equals, hashCode: p.hash)..addAll({
      for (final file in files) file.absolutePath: file,
    }),
  );

  /// Imported files that contain parse errors.
  late final List<HeimdallSourceFile> filesWithParseErrors = List.unmodifiable(files.where((file) => file.hasErrors));

  /// Parse errors reported across imported files.
  late final List<HeimdallParseError> parseErrors = List.unmodifiable([
    for (final file in files) ...file.parseErrors,
  ]);

  /// Total parse error count across imported files.
  late final int parseErrorCount = parseErrors.length;

  /// Files with caller-supplied semantic diagnostics. The default importer
  /// only parses source and leaves this list empty.
  late final List<HeimdallSourceFile> filesWithAnalysisDiagnostics = List.unmodifiable(
    files.where((file) => file.analysisDiagnostics.isNotEmpty),
  );

  /// Caller-supplied semantic diagnostics across imported files.
  late final List<HeimdallAnalysisDiagnostic> analysisDiagnostics = List.unmodifiable([
    for (final file in files) ...file.analysisDiagnostics,
  ]);

  /// Total caller-supplied semantic diagnostic count across imported files.
  late final int analysisDiagnosticCount = analysisDiagnostics.length;

  /// All top-level declarations found in imported files.
  ///
  /// Items retain their original analyzer node and share their imported file.
  late final List<HeimdallDeclaration> declarations = List.unmodifiable([
    for (final file in files)
      for (final node in file.declarations) HeimdallDeclaration(node, file),
  ]);

  /// Public top-level declarations found in imported files.
  late final List<HeimdallDeclaration> publicDeclarations = List.unmodifiable([
    for (final file in files)
      for (final node in file.publicDeclarations) declarationOf(node),
  ]);

  /// Private top-level declarations found in imported files.
  late final List<HeimdallDeclaration> privateDeclarations = List.unmodifiable([
    for (final file in files)
      for (final node in file.privateDeclarations) declarationOf(node),
  ]);

  /// Declarations that represent Dart types.
  ///
  /// This is the source used by `Heimdall.classes()`, preventing functions,
  /// typedefs, and top-level variables from being evaluated as classes.
  late final List<HeimdallDeclaration> typeDeclarations = List.unmodifiable([
    for (final file in files)
      for (final node in file.typeDeclarations) declarationOf(node),
  ]);

  /// Public type declarations found in imported files.
  late final List<HeimdallDeclaration> publicTypeDeclarations = List.unmodifiable([
    for (final file in files)
      for (final node in file.publicTypeDeclarations) declarationOf(node),
  ]);

  /// Private type declarations found in imported files.
  late final List<HeimdallDeclaration> privateTypeDeclarations = List.unmodifiable([
    for (final file in files)
      for (final node in file.privateTypeDeclarations) declarationOf(node),
  ]);

  /// Classes and named mixin applications ([ClassTypeAlias]) in imported files.
  /// Filter each declaration's `node` when only [ClassDeclaration] is needed.
  late final List<HeimdallDeclaration> classDeclarations = List.unmodifiable([
    for (final file in files)
      for (final node in file.classDeclarations) declarationOf(node),
  ]);

  /// Public class declarations found in imported files.
  late final List<HeimdallDeclaration> publicClassDeclarations = List.unmodifiable([
    for (final file in files)
      for (final node in file.publicClassDeclarations) declarationOf(node),
  ]);

  /// Private class declarations found in imported files.
  late final List<HeimdallDeclaration> privateClassDeclarations = List.unmodifiable([
    for (final file in files)
      for (final node in file.privateClassDeclarations) declarationOf(node),
  ]);

  /// Abstract class declarations found in imported files.
  late final List<HeimdallDeclaration> abstractClasses = List.unmodifiable([
    for (final file in files)
      for (final node in file.abstractClasses) declarationOf(node),
  ]);

  /// Sealed class declarations found in imported files.
  late final List<HeimdallDeclaration> sealedClasses = List.unmodifiable([
    for (final file in files)
      for (final node in file.sealedClasses) declarationOf(node),
  ]);

  /// Base class declarations found in imported files.
  late final List<HeimdallDeclaration> baseClasses = List.unmodifiable([
    for (final file in files)
      for (final node in file.baseClasses) declarationOf(node),
  ]);

  /// Interface class declarations found in imported files.
  late final List<HeimdallDeclaration> interfaceClasses = List.unmodifiable([
    for (final file in files)
      for (final node in file.interfaceClasses) declarationOf(node),
  ]);

  /// Final class declarations found in imported files.
  late final List<HeimdallDeclaration> finalClasses = List.unmodifiable([
    for (final file in files)
      for (final node in file.finalClasses) declarationOf(node),
  ]);

  /// Mixin declarations found in imported files.
  late final List<HeimdallDeclaration> mixinDeclarations = List.unmodifiable([
    for (final file in files)
      for (final node in file.mixinDeclarations) declarationOf(node),
  ]);

  /// Public mixin declarations found in imported files.
  late final List<HeimdallDeclaration> publicMixinDeclarations = List.unmodifiable([
    for (final file in files)
      for (final node in file.publicMixinDeclarations) declarationOf(node),
  ]);

  /// Private mixin declarations found in imported files.
  late final List<HeimdallDeclaration> privateMixinDeclarations = List.unmodifiable([
    for (final file in files)
      for (final node in file.privateMixinDeclarations) declarationOf(node),
  ]);

  /// Enum declarations found in imported files.
  late final List<HeimdallDeclaration> enumDeclarations = List.unmodifiable([
    for (final file in files)
      for (final node in file.enumDeclarations) declarationOf(node),
  ]);

  /// Public enum declarations found in imported files.
  late final List<HeimdallDeclaration> publicEnumDeclarations = List.unmodifiable([
    for (final file in files)
      for (final node in file.publicEnumDeclarations) declarationOf(node),
  ]);

  /// Private enum declarations found in imported files.
  late final List<HeimdallDeclaration> privateEnumDeclarations = List.unmodifiable([
    for (final file in files)
      for (final node in file.privateEnumDeclarations) declarationOf(node),
  ]);

  /// Extension declarations found in imported files.
  late final List<HeimdallDeclaration> extensionDeclarations = List.unmodifiable([
    for (final file in files)
      for (final node in file.extensionDeclarations) declarationOf(node),
  ]);

  /// Public extension declarations found in imported files.
  late final List<HeimdallDeclaration> publicExtensionDeclarations = List.unmodifiable([
    for (final file in files)
      for (final node in file.publicExtensionDeclarations) declarationOf(node),
  ]);

  /// Private extension declarations found in imported files.
  late final List<HeimdallDeclaration> privateExtensionDeclarations = List.unmodifiable([
    for (final file in files)
      for (final node in file.privateExtensionDeclarations) declarationOf(node),
  ]);

  /// Extension type declarations found in imported files.
  late final List<HeimdallDeclaration> extensionTypeDeclarations = List.unmodifiable([
    for (final file in files)
      for (final node in file.extensionTypeDeclarations) declarationOf(node),
  ]);

  /// Public extension type declarations found in imported files.
  late final List<HeimdallDeclaration> publicExtensionTypeDeclarations = List.unmodifiable([
    for (final file in files)
      for (final node in file.publicExtensionTypeDeclarations) declarationOf(node),
  ]);

  /// Private extension type declarations found in imported files.
  late final List<HeimdallDeclaration> privateExtensionTypeDeclarations = List.unmodifiable([
    for (final file in files)
      for (final node in file.privateExtensionTypeDeclarations) declarationOf(node),
  ]);

  /// Type aliases found in imported files.
  late final List<HeimdallDeclaration> typeAliases = List.unmodifiable([
    for (final file in files)
      for (final node in file.typeAliases) declarationOf(node),
  ]);

  /// Public type aliases found in imported files.
  late final List<HeimdallDeclaration> publicTypeAliases = List.unmodifiable([
    for (final file in files)
      for (final node in file.publicTypeAliases) declarationOf(node),
  ]);

  /// Private type aliases found in imported files.
  late final List<HeimdallDeclaration> privateTypeAliases = List.unmodifiable([
    for (final file in files)
      for (final node in file.privateTypeAliases) declarationOf(node),
  ]);

  /// Top-level functions found in imported files.
  late final List<HeimdallDeclaration> topLevelFunctions = List.unmodifiable([
    for (final file in files)
      for (final node in file.topLevelFunctions) declarationOf(node),
  ]);

  /// Public top-level functions found in imported files.
  late final List<HeimdallDeclaration> publicTopLevelFunctions = List.unmodifiable([
    for (final file in files)
      for (final node in file.publicTopLevelFunctions) declarationOf(node),
  ]);

  /// Private top-level functions found in imported files.
  late final List<HeimdallDeclaration> privateTopLevelFunctions = List.unmodifiable([
    for (final file in files)
      for (final node in file.privateTopLevelFunctions) declarationOf(node),
  ]);

  /// Top-level variable declarations found in imported files.
  late final List<HeimdallDeclaration> topLevelVariables = List.unmodifiable([
    for (final file in files)
      for (final node in file.topLevelVariables) declarationOf(node),
  ]);

  /// Individual public top-level variables found in imported files.
  late final List<VariableDeclaration> publicTopLevelVariableDeclarations = List.unmodifiable([
    for (final file in files) ...file.publicTopLevelVariableDeclarations,
  ]);

  /// Individual private top-level variables found in imported files.
  late final List<VariableDeclaration> privateTopLevelVariableDeclarations = List.unmodifiable([
    for (final file in files) ...file.privateTopLevelVariableDeclarations,
  ]);

  /// Top-level declarations that have annotations.
  late final List<HeimdallDeclaration> annotatedDeclarations = List.unmodifiable([
    for (final file in files)
      for (final node in file.annotatedDeclarations) declarationOf(node),
  ]);

  /// Type declarations that have annotations.
  late final List<HeimdallDeclaration> annotatedTypeDeclarations = List.unmodifiable([
    for (final file in files)
      for (final node in file.annotatedTypeDeclarations) declarationOf(node),
  ]);

  /// Class members found in imported type declarations.
  late final List<ClassMember> classMembers = List.unmodifiable([
    for (final file in files) ...file.classMembers,
  ]);

  /// Method declarations found in imported type declarations.
  late final List<MethodDeclaration> methods = List.unmodifiable([
    for (final file in files) ...file.methods,
  ]);

  /// Public method declarations found in imported type declarations.
  late final List<MethodDeclaration> publicMethods = List.unmodifiable([
    for (final file in files) ...file.publicMethods,
  ]);

  /// Private method declarations found in imported type declarations.
  late final List<MethodDeclaration> privateMethods = List.unmodifiable([
    for (final file in files) ...file.privateMethods,
  ]);

  /// Static method declarations found in imported type declarations.
  late final List<MethodDeclaration> staticMethods = List.unmodifiable([
    for (final file in files) ...file.staticMethods,
  ]);

  /// Instance method declarations found in imported type declarations.
  late final List<MethodDeclaration> instanceMethods = List.unmodifiable([
    for (final file in files) ...file.instanceMethods,
  ]);

  /// Field declarations found in imported type declarations.
  late final List<FieldDeclaration> fields = List.unmodifiable([
    for (final file in files) ...file.fields,
  ]);

  /// Public field declarations found in imported type declarations.
  late final List<FieldDeclaration> publicFields = List.unmodifiable([
    for (final file in files) ...file.publicFields,
  ]);

  /// Private field declarations found in imported type declarations.
  late final List<FieldDeclaration> privateFields = List.unmodifiable([
    for (final file in files) ...file.privateFields,
  ]);

  /// Individual public field variables found in imported type declarations.
  late final List<VariableDeclaration> publicFieldVariables = List.unmodifiable([
    for (final file in files) ...file.publicFieldVariables,
  ]);

  /// Individual private field variables found in imported type declarations.
  late final List<VariableDeclaration> privateFieldVariables = List.unmodifiable([
    for (final file in files) ...file.privateFieldVariables,
  ]);

  /// Static field declarations found in imported type declarations.
  late final List<FieldDeclaration> staticFields = List.unmodifiable([
    for (final file in files) ...file.staticFields,
  ]);

  /// Instance field declarations found in imported type declarations.
  late final List<FieldDeclaration> instanceFields = List.unmodifiable([
    for (final file in files) ...file.instanceFields,
  ]);

  /// Final field declarations found in imported type declarations.
  late final List<FieldDeclaration> finalFields = List.unmodifiable([
    for (final file in files) ...file.finalFields,
  ]);

  /// Mutable field declarations found in imported type declarations.
  late final List<FieldDeclaration> mutableFields = List.unmodifiable([
    for (final file in files) ...file.mutableFields,
  ]);

  /// Const field declarations found in imported type declarations.
  late final List<FieldDeclaration> constFields = List.unmodifiable([
    for (final file in files) ...file.constFields,
  ]);

  /// Constructor declarations found in imported type declarations.
  late final List<ConstructorDeclaration> constructors = List.unmodifiable([
    for (final file in files) ...file.constructors,
  ]);

  /// Executable class members found in imported type declarations.
  late final List<ClassMember> codeUnits = List.unmodifiable([
    for (final file in files) ...file.codeUnits,
  ]);

  /// Public constructor declarations found in imported type declarations.
  late final List<ConstructorDeclaration> publicConstructors = List.unmodifiable([
    for (final file in files) ...file.publicConstructors,
  ]);

  /// Private constructor declarations found in imported type declarations.
  late final List<ConstructorDeclaration> privateConstructors = List.unmodifiable([
    for (final file in files) ...file.privateConstructors,
  ]);

  /// Const constructor declarations found in imported type declarations.
  late final List<ConstructorDeclaration> constConstructors = List.unmodifiable([
    for (final file in files) ...file.constConstructors,
  ]);

  /// Factory constructor declarations found in imported type declarations.
  late final List<ConstructorDeclaration> factoryConstructors = List.unmodifiable([
    for (final file in files) ...file.factoryConstructors,
  ]);

  /// Class members that have annotations.
  late final List<ClassMember> annotatedMembers = List.unmodifiable([
    for (final file in files) ...file.annotatedMembers,
  ]);

  /// All dependency directives found in imported files.
  ///
  /// Includes imports, exports, parts, and part-of directives, all as real
  /// analyzer [Directive] nodes. Use [dependencyOf] for project-owned metadata.
  late final List<Directive> dependencies = List.unmodifiable([
    for (final file in files) ...file.dependencies,
  ]);

  /// All import directives found in imported files.
  late final List<ImportDirective> importDirectives = List.unmodifiable([
    for (final file in files) ...file.importDirectives,
  ]);

  /// All export directives found in imported files.
  late final List<ExportDirective> exportDirectives = List.unmodifiable([
    for (final file in files) ...file.exportDirectives,
  ]);

  /// All part directives found in imported files.
  late final List<PartDirective> partDirectives = List.unmodifiable([
    for (final file in files) ...file.partDirectives,
  ]);

  /// All part-of directives found in imported files.
  late final List<PartOfDirective> partOfDirectives = List.unmodifiable([
    for (final file in files) ...file.partOfDirectives,
  ]);

  /// All `dart:` imports found in imported files.
  late final List<ImportDirective> dartImports = List.unmodifiable([
    for (final file in files) ...file.dartImports,
  ]);

  /// All `package:` imports found in imported files.
  late final List<ImportDirective> packageImports = List.unmodifiable([
    for (final file in files) ...file.packageImports,
  ]);

  /// All relative imports found in imported files.
  late final List<ImportDirective> relativeImports = List.unmodifiable([
    for (final file in files) ...file.relativeImports,
  ]);

  /// Relative imports that go to a parent directory.
  late final List<ImportDirective> relativeUpwardImports = List.unmodifiable([
    for (final file in files) ...file.relativeUpwardImports,
  ]);

  /// Relative imports that stay in the current directory.
  late final List<ImportDirective> relativeSameDirectoryImports = List.unmodifiable([
    for (final file in files) ...file.relativeSameDirectoryImports,
  ]);

  /// Package imports that target this package.
  late final List<ImportDirective> internalPackageImports = List.unmodifiable(
    packageImports.where(_isInternalPackageDirective),
  );

  /// Package imports that target another package.
  late final List<ImportDirective> externalPackageImports = List.unmodifiable(
    packageImports.where(
      (directive) => directive.targetUris
          .map(Uri.tryParse)
          .whereType<Uri>()
          .any((uri) => uri.scheme == 'package' && uri.pathSegments.firstOrNull != packageOf(dependencyOf(directive).file).name),
    ),
  );

  /// Package imports that target a `src/` path.
  late final List<ImportDirective> packageSrcImports = List.unmodifiable(packageImports.where(_isPackageSrcDirective));

  /// Imports resolved to imported local files.
  late final List<ImportDirective> resolvedImports = List.unmodifiable([
    for (final file in files) ...file.resolvedImports(this),
  ]);

  /// Local imports not resolved to imported files.
  late final List<ImportDirective> unresolvedLocalImports = List.unmodifiable([
    for (final file in files) ...file.unresolvedLocalImports(this),
  ]);

  /// Imports that point outside the imported source set.
  late final List<ImportDirective> externalImports = List.unmodifiable([
    for (final file in files) ...file.externalImports(this),
  ]);

  /// All prefixed imports found in imported files.
  late final List<ImportDirective> prefixedImports = List.unmodifiable([
    for (final file in files) ...file.prefixedImports,
  ]);

  /// All deferred imports found in imported files.
  late final List<ImportDirective> deferredImports = List.unmodifiable([
    for (final file in files) ...file.deferredImports,
  ]);

  /// All imports with combinators found in imported files.
  late final List<ImportDirective> combinatorImports = List.unmodifiable([
    for (final file in files) ...file.combinatorImports,
  ]);

  /// All `dart:` exports found in imported files.
  late final List<ExportDirective> dartExports = List.unmodifiable([
    for (final file in files) ...file.dartExports,
  ]);

  /// All `package:` exports found in imported files.
  late final List<ExportDirective> packageExports = List.unmodifiable([
    for (final file in files) ...file.packageExports,
  ]);

  /// All relative exports found in imported files.
  late final List<ExportDirective> relativeExports = List.unmodifiable([
    for (final file in files) ...file.relativeExports,
  ]);

  /// Exports resolved to imported local files.
  late final List<ExportDirective> resolvedExports = List.unmodifiable([
    for (final file in files) ...file.resolvedExports(this),
  ]);

  /// Local exports not resolved to imported files.
  late final List<ExportDirective> unresolvedLocalExports = List.unmodifiable([
    for (final file in files) ...file.unresolvedLocalExports(this),
  ]);

  /// Exports that point outside the imported source set.
  late final List<ExportDirective> externalExports = List.unmodifiable([
    for (final file in files) ...file.externalExports(this),
  ]);

  /// All exports with combinators found in imported files.
  late final List<ExportDirective> combinatorExports = List.unmodifiable([
    for (final file in files) ...file.combinatorExports,
  ]);

  /// Part directives resolved to imported part files.
  late final List<PartDirective> resolvedParts = List.unmodifiable([
    for (final file in files) ...file.resolvedParts(this),
  ]);

  /// Part directives not resolved to imported part files.
  late final List<PartDirective> unresolvedParts = List.unmodifiable([
    for (final file in files) ...file.unresolvedParts(this),
  ]);

  /// Finds an imported file by path relative to [rootPath].
  ///
  /// [relativePath] is a filesystem path, not a Dart URI. Normalizes separators
  /// and `.`/`..` segments before looking up the path. Returns null if no
  /// imported file matches; this method does not read the filesystem.
  HeimdallSourceFile? fileByRelativePath(String relativePath) {
    final normalized = p.normalize(p.join(rootPath, relativePath));
    return filesByPath[normalized];
  }

  /// Returns declarations whose `relativePath` satisfies [pathPattern].
  ///
  /// [pathPattern] uses [pathMatches] against paths relative to [rootPath].
  /// Returns an unmodifiable list of the project's canonical declarations.
  List<HeimdallDeclaration> declarationsInPath(String pathPattern) {
    return List.unmodifiable(
      declarations.where((declaration) => pathMatches(declaration.relativePath, pathPattern)),
    );
  }

  /// Returns type-reference declarations exported by [file].
  ///
  /// Includes public type declarations and aliases from the file, public
  /// declarations from `part` files, and declarations exported by local barrels,
  /// following transitive local exports and respecting `show`/`hide`
  /// combinators.
  /// [file] must come from this snapshot. Returns a cached, unmodifiable list
  /// of the original analyzer nodes; consultation libraries are excluded.
  List<CompilationUnitMember> exportedTypeDeclarationsOf(
    HeimdallSourceFile file,
  ) {
    return declarationNamespace.exportedTypes(file);
  }

  /// Returns type declarations visible through a local directive.
  ///
  /// For imports and exports, applies the directive's own combinators to the
  /// exported API of the target file.
  /// [directive] must be imported into this snapshot. Combines every resolved
  /// local URI branch, deduplicates declarations and returns an unmodifiable
  /// list. Unresolved and external branches contribute no declarations.
  List<CompilationUnitMember> visibleTypeDeclarationsThrough(
    Directive directive,
  ) {
    return declarationNamespace.typesThrough(directive);
  }

  /// Returns type declarations visible through one resolved target branch.
  ///
  /// [directive] supplies import/export combinators; [targetFile] selects one
  /// local URI branch. Both must belong to this snapshot. Part directives also
  /// expose private declarations. The returned list is cached and unmodifiable.
  List<CompilationUnitMember> visibleTypeDeclarationsThroughTarget(
    Directive directive,
    HeimdallSourceFile targetFile,
  ) {
    return declarationNamespace.visibleTypes(directive, targetFile);
  }

  late final _dependenciesByNode = Map<Directive, HeimdallDependency>.identity()
    ..addEntries([
      for (final file in files)
        for (final directive in {...file.directives, ...file.dependencies}) MapEntry(directive, _dependencyResolver.resolve(directive, file)),
    ]);

  /// Returns immutable dependency metadata for a directive in this snapshot.
  ///
  /// [node] is the original directive returned by an imported source file.
  /// Repeated calls return the same object, including unresolved URI branches.
  /// Throws [StateError] for nodes outside this snapshot. Resolution uses only
  /// the snapshot's files and package metadata and does not read target files.
  HeimdallDependency dependencyOf(Directive node) {
    final dependency = _dependenciesByNode[node];
    if (dependency == null) {
      throw StateError('Directive does not belong to this HeimdallProject.');
    }
    return dependency;
  }

  late final _dependencyResolver = DependencyResolver(filesByPath, _defaultPackage);

  bool _isInternalPackageDirective(UriBasedDirective directive) {
    final name = packageOf(dependencyOf(directive).file).name;
    if (name == null) {
      return false;
    }
    return directive.targetUris
        .map(Uri.tryParse)
        .whereType<Uri>()
        .any(
          (uri) => uri.scheme == 'package' && uri.pathSegments.firstOrNull == name,
        );
  }

  bool _isPackageSrcDirective(UriBasedDirective directive) {
    return directive.targetUris
        .map(Uri.tryParse)
        .whereType<Uri>()
        .any(
          (uri) => uri.scheme == 'package' && uri.pathSegments.length > 1 && uri.pathSegments[1] == 'src',
        );
  }
}
