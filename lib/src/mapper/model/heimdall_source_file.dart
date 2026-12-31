import 'package:collection/collection.dart' show groupBy;
import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/mapper/processor/export.dart';
import 'package:meta/meta.dart';

/// Parsed Dart syntax, diagnostics and canonical children of one physical file.
///
/// [file] owns content and paths; this model owns the recovered [unit] and the
/// declarations physically written in it. Each declaration model is created once
/// on first access to [members], sharing the original analyzer nodes.
///
/// Library ownership is broader than physical ownership: a library and its local
/// parts can share [libraryUnits] while keeping separate [members]. These links
/// use only the imported selection; missing files are never read on demand.
/// Collections are immutable, but the shared AST must be treated as read-only.
final class HeimdallSourceFile {
  /// Captures syntax and diagnostics from the same source parse.
  ///
  /// [file] and [unit] must describe the same imported content. Diagnostic lists
  /// are copied; semantic resolution is only recorded when explicitly supplied.
  /// The assembler attaches the owning project before library metadata is used.
  /// This constructor does not create declaration or internal-member wrappers.
  @internal
  HeimdallSourceFile.imported({
    required this.file,
    required this.unit,
    required List<HeimdallParseError> parseErrors,
    this.isResolved = false,
    List<HeimdallAnalysisDiagnostic> analysisDiagnostics = const [],
  }) : parseErrors = List.unmodifiable(parseErrors),
       analysisDiagnostics = List.unmodifiable(analysisDiagnostics);

  /// Physical source snapshot associated during import.
  final HeimdallFile file;

  /// Original parsed AST; queries must not modify it.
  final CompilationUnit unit;

  /// Whether the caller supplied semantic resolution alongside this AST.
  ///
  /// The default file importer leaves this false. Setting it records a claim
  /// about the supplied AST; it does not invoke the analyzer or resolve names.
  final bool isResolved;

  /// Syntax diagnostics captured together with the recovered AST.
  ///
  /// Errors do not prevent declaration collection from the recovered syntax.
  /// Locations refer to [file]'s imported content, not a later filesystem read.
  final List<HeimdallParseError> parseErrors;

  /// Optional semantic diagnostics, kept separate from parsing errors.
  ///
  /// These are supplied by the caller rather than computed from [isResolved].
  /// The default parsing importer leaves the immutable collection empty.
  final List<HeimdallAnalysisDiagnostic> analysisDiagnostics;

  late final HeimdallProject _project;
  List<HeimdallSourceFile>? _referenceUnits;

  /// Records library membership supplied by the analyzer for external sources.
  @internal
  void attachReferenceLibrary(List<HeimdallSourceFile> units) {
    if (_referenceUnits != null || !units.contains(this)) {
      throw ArgumentError('Reference library membership must be assigned once and contain this source.');
    }
    _referenceUnits = units;
  }

  /// Canonical declarations physically present in this unit.
  ///
  /// Preserves the AST's top-level declaration order, including functions and
  /// variable statements. It does not merge declarations from parts or initialize
  /// internal members. Repeated access returns the same wrappers and list.
  late final List<HeimdallDeclaration> members = const SourceMemberCollector().collectDeclarations(this);

  /// Written types in this physical unit, preserving duplicate declarations.
  @internal
  late final Map<String, List<HeimdallDeclaration>> declaredTypesByName = Map.unmodifiable(
    groupBy(
      members.where((model) => model.isTypeDeclaration || model.node is TypeAlias),
      (model) => model.name,
    ).map((name, models) => MapEntry(name, List<HeimdallDeclaration>.unmodifiable(models))),
  );

  /// Source URI of the local owning library, or this unit if no owner was imported.
  late final Uri libraryUri = libraryUnits.firstWhere((unit) => unit.partOfDirectives.isEmpty, orElse: () => this).uri;

  /// Top-level directives declared in this file.
  late final List<Directive> directives = List.unmodifiable(unit.directives);

  /// Top-level declarations declared in this file.
  late final List<CompilationUnitMember> declarations = List.unmodifiable(members.map((item) => item.node));

  /// Directives that represent relationships with other files or libraries.
  late final List<Directive> dependencies = List.unmodifiable(directives.where((node) => node.isDependencyDirective));

  /// Written type and alias names across local library units.
  late final Set<String> libraryTypeNames = Set.unmodifiable({
    for (final unit in libraryUnits)
      for (final declaration in unit.members)
        if (declaration.isTypeDeclaration || declaration.node is TypeAlias) declaration.name,
  });

  /// Written function, accessor and variable names across local library units.
  late final Set<String> libraryValueNames = Set.unmodifiable({for (final unit in libraryUnits) ...unit.topLevelValueNames});

  /// Local written names that can shadow imported declarations.
  late final Set<String> libraryNames = Set.unmodifiable({...libraryTypeNames, ...libraryValueNames});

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
  late final List<Directive> typeReferenceDirectives = List.unmodifiable([...importDirectives, ...exportDirectives, ...partDirectives]);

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

  /// Exports with `show` or `hide` combinators.
  late final List<ExportDirective> combinatorExports = List.unmodifiable(exportDirectives.where((directive) => directive.combinators.isNotEmpty));

  /// Public top-level declarations.
  late final List<CompilationUnitMember> publicDeclarations = List.unmodifiable(
    members.where((declaration) => declaration.isPublic).map((item) => item.node),
  );

  /// Private top-level declarations.
  late final List<CompilationUnitMember> privateDeclarations = List.unmodifiable(
    members.where((declaration) => declaration.isPrivate).map((item) => item.node),
  );

  /// Top-level declarations that represent Dart types.
  late final List<CompilationUnitMember> typeDeclarations = List.unmodifiable(
    members.where((declaration) => declaration.isTypeDeclaration).map((declaration) => declaration.node),
  );

  /// Public type declarations.
  late final List<CompilationUnitMember> publicTypeDeclarations = List.unmodifiable(
    members.where((declaration) => declaration.isTypeDeclaration && declaration.isPublic).map((item) => item.node),
  );

  /// Private type declarations.
  late final List<CompilationUnitMember> privateTypeDeclarations = List.unmodifiable(
    members.where((declaration) => declaration.isTypeDeclaration && declaration.isPrivate).map((item) => item.node),
  );

  /// Classes and named mixin applications ([ClassTypeAlias]) in this file.
  /// Use `whereType<ClassDeclaration>()` when only class bodies are needed.
  late final List<CompilationUnitMember> classDeclarations = List.unmodifiable(
    declarations.where((node) => node is ClassDeclaration || node is ClassTypeAlias),
  );

  /// Public class declarations in this file.
  late final List<CompilationUnitMember> publicClassDeclarations = List.unmodifiable(
    publicTypeDeclarations.where((node) => node is ClassDeclaration || node is ClassTypeAlias),
  );

  /// Private class declarations in this file.
  late final List<CompilationUnitMember> privateClassDeclarations = List.unmodifiable(
    privateTypeDeclarations.where((node) => node is ClassDeclaration || node is ClassTypeAlias),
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

  /// Written names of top-level functions, accessors, and individual variables.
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
  late final List<ClassMember> classMembers = List.unmodifiable([
    for (final declaration in members)
      if (declaration.isTypeDeclaration) ...declaration.syntaxMembers,
  ]);

  /// Parameters of declared signatures, in file rule diagnostic order.
  /// Excludes local functions, closures and function-type parameters.
  @internal
  late final List<FormalParameter> signatureParameters = List.unmodifiable([
    for (final function in topLevelFunctions) ...?function.functionExpression.parameters?.parameters,
    for (final declaration in members) ...[
      ...?declaration.primaryConstructor?.formalParameters.parameters,
      for (final member in declaration.syntaxMembers) ...member.formalParameters,
    ],
  ]);

  /// Public class members declared by every type in this file.
  late final List<ClassMember> publicClassMembers = List.unmodifiable(classMembers.where((member) => member.isPublic));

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
  late final List<FieldDeclaration> staticFields = List.unmodifiable(fields.where((field) => field.isStatic));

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
  late final List<ClassMember> codeUnits = List.unmodifiable([...methods, ...constructors]);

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

  /// `true` when the analyzer reported parse errors.
  late final bool hasErrors = parseErrors.isNotEmpty;

  late final SourceLibraryMetadata _library = _referenceUnits == null
      ? const SourceLibraryCollector().collectLibrary(this, _project)
      : (
          units: _referenceUnits!,
          directives: List.unmodifiable([
            for (final source in _referenceUnits!) ...[...source.importDirectives, ...source.partDirectives],
          ]),
        );

  /// Local source units that share this unit's library ownership.
  ///
  /// A library source contains itself and its imported parts. For a part source,
  /// owner files are found through their written `part` directives and contribute
  /// their other parts. The current source is always present, even if no owner
  /// was imported. The result shares one lazy collection with [libraryDependencies].
  List<HeimdallSourceFile> get libraryUnits => _library.units;

  /// Written imports and parts available through local library ownership.
  ///
  /// Starts with this source's imports followed by its parts; part sources also
  /// receive those directives from imported owners. Exports and `part of` nodes
  /// are not included. This is syntax available for queries, not resolved symbols.
  List<Directive> get libraryDependencies => _library.directives;

  /// Imported source units named directly by this unit's part directives.
  ///
  /// Computed once from the selected files, deduplicating destinations while
  /// preserving first occurrence. Missing, excluded or external destinations
  /// do not enter the list. A named `part of` does not itself create a reverse link.
  late final List<HeimdallSourceFile> partUnits = _referenceUnits == null
      ? const SourceLibraryCollector().collectParts(this, _project)
      : List.unmodifiable(partOfDirectives.isEmpty ? _referenceUnits!.where((source) => !identical(source, this)) : const <HeimdallSourceFile>[]);

  /// Written URI branches shared by file policy evaluations.
  ///
  /// Includes imports, exports, parts and URI-based `part of`, with every literal
  /// conditional alternative and repeated target. Unreadable URI literal values
  /// and named `part of` declarations produce no entries; target existence is
  /// not checked during this collection.
  late final List<HeimdallSourceUri> sourceUris = const SourceUriCollector().collect(this);

  /// Original syntax locations collected once for this unit.
  ///
  /// Contains AST nodes with depth, non-synthetic code tokens and declaration
  /// anchors for position-based queries. It stores source locations rather than
  /// inferred types or answers to a particular rule.
  late final SyntaxLocations syntaxLocations = SyntaxLocationProcessor.collectSyntaxLocations(unit);

  /// Expression occurrences shared with the canonical declaration models.
  ///
  /// Concatenates each declaration's collection, including nested closures,
  /// parameter defaults and metadata. Standalone directive syntax is outside
  /// these declaration roots; this aggregate does not perform another AST walk.
  late final List<Expression> expressions = List.unmodifiable([for (final member in members) ...member.expressions]);

  /// Written assignments grouped by their original lexical bindings.
  ///
  /// Only supported writes to simple identifiers with a lexical binding qualify.
  /// Stored offsets mark write ends; promotion queries decide separately whether
  /// a write invalidates a type fact at a particular reference position.
  late final List<BindingWrites> promotionWrites = FlowWriteCollector.collectWrites(expressions);

  /// Sets the owning snapshot without evaluating any derived collections.
  ///
  /// The assembler calls this for selected sources after attaching the file's
  /// reverse unit link; a different reverse link throws [ArgumentError]. The
  /// private `late final` owner permits only one assignment. It supplies source
  /// inputs for lazy library collection, not a retained processing service.
  @internal
  void attachProject(HeimdallProject project) {
    if (!identical(file.compilationUnit, this)) {
      throw ArgumentError('The source unit must be attached to its physical file.');
    }

    _project = project;
  }
}
