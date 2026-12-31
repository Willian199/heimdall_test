import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/mapper/processor/project_directive_collector.dart';
import 'package:heimdall_test/src/mapper/processor/source_library_collector.dart';
import 'package:heimdall_test/src/util/analysis/language_types.dart';
import 'package:meta/meta.dart';

/// Local source snapshot selected for rule evaluation, with lazy model aggregates.
///
/// [validationFiles] holds physical file content and locations; [files] exposes
/// their parsed Dart source models. Declarations and internal member models are
/// created once on their owning source or declaration and reused by aggregates.
/// SDK/package ASTs read by consultation queries never join this source selection.
///
/// Lists are immutable and initialized on first access. Entries retain the
/// original, mutable analyzer AST nodes, which callers must treat as read-only.
/// Top-level collections return [HeimdallDeclaration] models; internal syntax
/// collections such as [methods] and [fields] return AST nodes instead.
///
/// Public/private filters describe written names, not the library's exported API.
/// Subsets preserve file order and their source projection's order; projections
/// that group kinds, such as [codeUnits], need not have global source-offset order.
final class HeimdallProject {
  /// Copies the selected files, packages and import configuration into a snapshot.
  ///
  /// Paths and package identity are supplied by the importer. The assembler must
  /// connect file/unit and source/project ownership before returning this model.
  /// [createReferenceSources] receives the project with its local inputs in
  /// place and must return its fully configured registry.
  @internal
  HeimdallProject.imported({
    required this.rootPath,
    required this.packageRootPath,
    required this.packageName,
    required List<HeimdallFile> validationFiles,
    required List<HeimdallPackage> packages,
    required this.referenceOptions,
    required ReferenceSourceRegistry Function(HeimdallProject) createReferenceSources,
    required List<ImportOption> importOptions,
  }) : validationFiles = List.unmodifiable(validationFiles),
       packages = List.unmodifiable(packages),
       importOptions = List.unmodifiable(importOptions) {
    _referenceSources = createReferenceSources(this);
  }

  /// Absolute directory scanned by the importer, also the relative-path base.
  ///
  /// This can be a subtree such as `package/lib/src`; it is not necessarily
  /// the directory containing the primary package's manifest.
  final String rootPath;

  /// Absolute root of the primary package found for the scan directory.
  ///
  /// Sources in nested packages keep their own package owner. Use that owner's
  /// root when a query concerns a particular source rather than the scan as a whole.
  final String packageRootPath;

  /// Name from the primary package's manifest, or null when unavailable.
  ///
  /// This default identity does not replace names carried by nested packages.
  /// It is metadata, not a check that the package can be resolved externally.
  final String? packageName;

  /// Physical source snapshots accepted by the import filters.
  ///
  /// The importer orders these by relative path. External SDK/package sources
  /// read during type queries are never appended to this selection.
  final List<HeimdallFile> validationFiles;

  /// Parsed source models paired with [validationFiles], in the same order.
  ///
  /// Access creates the aggregate list, not a new parse. Each entry is the same
  /// model linked from its physical file's `compilationUnit`.
  late final List<HeimdallSourceFile> files = List.unmodifiable(validationFiles.map((file) => file.compilationUnit));

  /// Reverse ownership of local parts in the original project order.
  @internal
  late final Map<HeimdallSourceFile, List<HeimdallSourceFile>> partOwners = const SourceLibraryCollector().collectOwners(files);

  /// Primary package followed by the distinct nested package instances discovered.
  ///
  /// The primary entry exists even when no source files were accepted.
  /// Consultation namespaces loaded by later queries do not extend this list.
  final List<HeimdallPackage> packages;

  /// File-selection configuration used to create this snapshot.
  ///
  /// The list is copied at construction. Keeping it records the import and its
  /// cache identity; changing filters requires importing a different snapshot.
  final List<ImportOption> importOptions;

  /// Permissions and SDK configuration for later external source reads.
  ///
  /// These options affect type consultation, not which local files are checked.
  /// No external AST or analyzer session is stored in this field.
  final ReferenceImportOptions referenceOptions;

  late final ReferenceSourceRegistry _referenceSources;

  /// Canonical source registry bound to this project during construction.
  @internal
  ReferenceSourceRegistry get referenceSources => _referenceSources;

  /// Source identities of language contracts in the configured SDK.
  @internal
  late final LanguageTypes languageTypes = LanguageTypes(this);

  /// Canonical internal member models across all top-level declarations.
  ///
  /// Unlike [classMembers], fields are split into one model per declared variable.
  /// Reading this aggregate initializes each declaration's lazy member collection.
  late final List<HeimdallMember> members = List.unmodifiable([for (final declaration in declarations) ...declaration.members]);

  /// Directory URI derived from [packageRootPath] for lexical path operations.
  ///
  /// It describes the primary package boundary only; it does not verify directory
  /// existence or describe the owners of sources from nested packages.
  late final Uri packageRootUri = Uri.directory(packageRootPath);

  /// Selected source models whose captured parse diagnostic list is nonempty.
  ///
  /// The AST may still contain recovered declarations. This filter does not rerun
  /// parsing or include caller-supplied semantic diagnostics.
  late final List<HeimdallSourceFile> filesWithParseErrors = List.unmodifiable(files.where((file) => file.hasErrors));

  /// Captured syntax diagnostics concatenated in imported file order.
  ///
  /// Each file retains its parser's diagnostic order. Messages and locations
  /// describe the imported content, even if the physical files later change.
  late final List<HeimdallParseError> parseErrors = List.unmodifiable([for (final file in files) ...file.parseErrors]);

  /// Number of entries in [parseErrors], including repeated messages.
  ///
  /// Counts diagnostics rather than affected files; use [filesWithParseErrors]
  /// when a rule needs the source models instead.
  late final int parseErrorCount = parseErrors.length;

  /// Sources with explicitly supplied analysis diagnostics.
  ///
  /// The default importer parses without semantic resolution, so this collection
  /// is empty unless models were supplied with additional analysis information.
  late final List<HeimdallSourceFile> filesWithAnalysisDiagnostics = List.unmodifiable(
    files.where((file) => file.analysisDiagnostics.isNotEmpty),
  );

  /// Caller-supplied analysis diagnostics concatenated in file order.
  ///
  /// This aggregation does not run semantic analysis or convert parse errors.
  /// The default import path leaves it empty.
  late final List<HeimdallAnalysisDiagnostic> analysisDiagnostics = List.unmodifiable([for (final file in files) ...file.analysisDiagnostics]);

  /// Number of entries in [analysisDiagnostics], rather than affected files.
  ///
  /// An empty result does not prove semantic correctness: the default importer
  /// does not populate these diagnostics.
  late final int analysisDiagnosticCount = analysisDiagnostics.length;

  /// Canonical models for all physically selected top-level declarations.
  ///
  /// Includes types, aliases, functions, accessors and variable statements.
  /// A statement such as `int a, b;` has one model here, not one per variable.
  late final List<HeimdallDeclaration> declarations = List.unmodifiable([for (final unit in files) ...unit.members]);

  /// Top-level models accepted by the declaration-name visibility predicate.
  ///
  /// This is a syntax filter, not the package's exported API. Multi-variable
  /// statements keep their single declaration model; use the individual variable
  /// projections when visibility must be checked for each variable.
  late final List<HeimdallDeclaration> publicDeclarations = List.unmodifiable(declarations.where((declaration) => declaration.isPublic));

  /// Top-level models accepted by the private-name visibility predicate.
  ///
  /// Underscore names and unnamed extensions qualify. This is the complement
  /// of [publicDeclarations] under that predicate, not an export-namespace query.
  late final List<HeimdallDeclaration> privateDeclarations = List.unmodifiable(declarations.where((declaration) => declaration.isPrivate));

  /// Class-like declarations accepted by the type-rule DSL.
  ///
  /// Includes classes, named mixin applications, mixins, enums, extensions and
  /// extension types. Ordinary typedefs are in [typeAliases]; functions and
  /// top-level variable statements are excluded.
  late final List<HeimdallDeclaration> typeDeclarations = List.unmodifiable(declarations.where((declaration) => declaration.isTypeDeclaration));

  /// Public-name entries of [typeDeclarations], retaining canonical model identity.
  ///
  /// Names accepted by the mapper's public-name predicate qualify.
  /// The enclosing package's exports and any imports do not affect this filter.
  late final List<HeimdallDeclaration> publicTypeDeclarations = List.unmodifiable(typeDeclarations.where((declaration) => declaration.isPublic));

  /// Private-name entries of [typeDeclarations], retaining canonical model identity.
  ///
  /// Names beginning with an underscore qualify.
  /// The enclosing package's exports and any imports do not affect this filter.
  late final List<HeimdallDeclaration> privateTypeDeclarations = List.unmodifiable(typeDeclarations.where((declaration) => declaration.isPrivate));

  /// Classes and named mixin applications, represented by canonical models.
  ///
  /// Both [ClassDeclaration] and [ClassTypeAlias] qualify. Filter the model's
  /// `node` when a rule specifically needs a class body.
  late final List<HeimdallDeclaration> classDeclarations = List.unmodifiable(
    typeDeclarations.where((declaration) => declaration.node is ClassDeclaration || declaration.node is ClassTypeAlias),
  );

  /// Public-name entries of [classDeclarations], retaining canonical model identity.
  ///
  /// Names accepted by the mapper's public-name predicate qualify.
  /// Includes qualifying named mixin applications, as in the unfiltered collection.
  late final List<HeimdallDeclaration> publicClassDeclarations = List.unmodifiable(classDeclarations.where((declaration) => declaration.isPublic));

  /// Private-name entries of [classDeclarations], retaining canonical model identity.
  ///
  /// Names beginning with an underscore qualify.
  /// Includes qualifying named mixin applications, as in the unfiltered collection.
  late final List<HeimdallDeclaration> privateClassDeclarations = List.unmodifiable(classDeclarations.where((declaration) => declaration.isPrivate));

  /// Class declarations with an explicit `abstract` keyword.
  ///
  /// Includes qualifying named mixin applications. This syntax filter does not
  /// infer abstractness from `sealed` or from unimplemented members.
  late final List<HeimdallDeclaration> abstractClasses = List.unmodifiable(classDeclarations.where((declaration) => declaration.isAbstract));

  /// Class declarations with an explicit `sealed` keyword.
  ///
  /// This records the written modifier; it does not enumerate permitted subtypes
  /// or resolve the declaration's hierarchy.
  late final List<HeimdallDeclaration> sealedClasses = List.unmodifiable(classDeclarations.where((declaration) => declaration.isSealed));

  /// Entries of [classDeclarations] with an explicit `base` keyword.
  ///
  /// Despite the getter's name, this collection does not include base mixin
  /// declarations; those remain available through [mixinDeclarations].
  late final List<HeimdallDeclaration> baseClasses = List.unmodifiable(classDeclarations.where((declaration) => declaration.isBase));

  /// Entries of [classDeclarations] with an explicit `interface` keyword.
  ///
  /// Implemented interfaces and inherited interface relationships are separate
  /// queries; they do not cause a class to enter this syntax filter.
  late final List<HeimdallDeclaration> interfaceClasses = List.unmodifiable(classDeclarations.where((declaration) => declaration.isInterface));

  /// Entries of [classDeclarations] with an explicit `final` keyword.
  ///
  /// This is a declaration modifier filter. It is unrelated to final field
  /// variables or whether instances contain mutable state.
  late final List<HeimdallDeclaration> finalClasses = List.unmodifiable(classDeclarations.where((declaration) => declaration.isFinal));

  /// Canonical models whose syntax is a [MixinDeclaration].
  ///
  /// Named mixin applications are class aliases in [classDeclarations], not mixin
  /// declarations. Inherited or externally consulted mixins are not added here.
  late final List<HeimdallDeclaration> mixinDeclarations = List.unmodifiable(typeDeclarations.where((declaration) => declaration.isMixin));

  /// Public-name entries of [mixinDeclarations], retaining canonical model identity.
  ///
  /// Names accepted by the mapper's public-name predicate qualify.
  /// The enclosing package's exports and any imports do not affect this filter.
  late final List<HeimdallDeclaration> publicMixinDeclarations = List.unmodifiable(mixinDeclarations.where((declaration) => declaration.isPublic));

  /// Private-name entries of [mixinDeclarations], retaining canonical model identity.
  ///
  /// Names beginning with an underscore qualify.
  /// The enclosing package's exports and any imports do not affect this filter.
  late final List<HeimdallDeclaration> privateMixinDeclarations = List.unmodifiable(mixinDeclarations.where((declaration) => declaration.isPrivate));

  /// Canonical models for enum declarations physically present in the files.
  ///
  /// Enum constants belong to their enum's syntax; this list contains the enum
  /// declarations, not one entry for each constant.
  late final List<HeimdallDeclaration> enumDeclarations = List.unmodifiable(typeDeclarations.where((declaration) => declaration.isEnum));

  /// Public-name entries of [enumDeclarations], retaining canonical model identity.
  ///
  /// Names accepted by the mapper's public-name predicate qualify.
  /// The enclosing package's exports and any imports do not affect this filter.
  late final List<HeimdallDeclaration> publicEnumDeclarations = List.unmodifiable(enumDeclarations.where((declaration) => declaration.isPublic));

  /// Private-name entries of [enumDeclarations], retaining canonical model identity.
  ///
  /// Names beginning with an underscore qualify.
  /// The enclosing package's exports and any imports do not affect this filter.
  late final List<HeimdallDeclaration> privateEnumDeclarations = List.unmodifiable(enumDeclarations.where((declaration) => declaration.isPrivate));

  /// Canonical models for ordinary extensions, including unnamed extensions.
  ///
  /// Extension types have their own [extensionTypeDeclarations] collection.
  /// Membership here says nothing about applicability to a receiver expression.
  late final List<HeimdallDeclaration> extensionDeclarations = List.unmodifiable(typeDeclarations.where((declaration) => declaration.isExtension));

  /// Public-name entries of [extensionDeclarations], retaining canonical model identity.
  ///
  /// Names accepted by the mapper's public-name predicate qualify.
  /// Unnamed extensions are excluded; their mapper visibility is private.
  late final List<HeimdallDeclaration> publicExtensionDeclarations = List.unmodifiable(
    extensionDeclarations.where((declaration) => declaration.isPublic),
  );

  /// Private-name entries of [extensionDeclarations], retaining canonical model identity.
  ///
  /// Names beginning with an underscore qualify.
  /// Unnamed extensions also qualify as private under the mapper's predicate.
  late final List<HeimdallDeclaration> privateExtensionDeclarations = List.unmodifiable(
    extensionDeclarations.where((declaration) => declaration.isPrivate),
  );

  /// Canonical models for written extension type declarations.
  ///
  /// These are distinct from ordinary extensions in [extensionDeclarations].
  /// The representation and primary-constructor syntax remain on each AST node.
  late final List<HeimdallDeclaration> extensionTypeDeclarations = List.unmodifiable(
    typeDeclarations.where((declaration) => declaration.isExtensionType),
  );

  /// Public-name entries of [extensionTypeDeclarations], retaining canonical model identity.
  ///
  /// Names accepted by the mapper's public-name predicate qualify.
  /// The enclosing package's exports and any imports do not affect this filter.
  late final List<HeimdallDeclaration> publicExtensionTypeDeclarations = List.unmodifiable(
    extensionTypeDeclarations.where((declaration) => declaration.isPublic),
  );

  /// Private-name entries of [extensionTypeDeclarations], retaining canonical model identity.
  ///
  /// Names beginning with an underscore qualify.
  /// The enclosing package's exports and any imports do not affect this filter.
  late final List<HeimdallDeclaration> privateExtensionTypeDeclarations = List.unmodifiable(
    extensionTypeDeclarations.where((declaration) => declaration.isPrivate),
  );

  /// Canonical models for typedef declarations in the selected source files.
  ///
  /// Includes aliases of types and function signatures. Named mixin applications
  /// are class aliases in [classDeclarations], rather than typedef entries here.
  late final List<HeimdallDeclaration> typeAliases = List.unmodifiable(declarations.where((declaration) => declaration.node is TypeAlias));

  /// Public-name entries of [typeAliases], retaining canonical model identity.
  ///
  /// Names accepted by the mapper's public-name predicate qualify.
  /// The enclosing package's exports and any imports do not affect this filter.
  late final List<HeimdallDeclaration> publicTypeAliases = List.unmodifiable(typeAliases.where((declaration) => declaration.isPublic));

  /// Private-name entries of [typeAliases], retaining canonical model identity.
  ///
  /// Names beginning with an underscore qualify.
  /// The enclosing package's exports and any imports do not affect this filter.
  late final List<HeimdallDeclaration> privateTypeAliases = List.unmodifiable(typeAliases.where((declaration) => declaration.isPrivate));

  /// Top-level function, getter and setter declaration models.
  ///
  /// Local functions and methods inside types are excluded. Accessor declarations
  /// qualify because the analyzer represents them as function declarations.
  late final List<HeimdallDeclaration> topLevelFunctions = List.unmodifiable(
    declarations.where((declaration) => declaration.node is FunctionDeclaration),
  );

  /// Public-name entries of [topLevelFunctions], retaining canonical model identity.
  ///
  /// Names accepted by the mapper's public-name predicate qualify.
  /// The enclosing package's exports and any imports do not affect this filter.
  late final List<HeimdallDeclaration> publicTopLevelFunctions = List.unmodifiable(topLevelFunctions.where((declaration) => declaration.isPublic));

  /// Private-name entries of [topLevelFunctions], retaining canonical model identity.
  ///
  /// Names beginning with an underscore qualify.
  /// The enclosing package's exports and any imports do not affect this filter.
  late final List<HeimdallDeclaration> privateTopLevelFunctions = List.unmodifiable(topLevelFunctions.where((declaration) => declaration.isPrivate));

  /// Models for top-level variable statements, preserving statement grouping.
  ///
  /// For `int a, _b;` this list has one declaration model. Individual visibility
  /// is available through [publicTopLevelVariableDeclarations] and its private
  /// counterpart, which return variable AST nodes instead.
  late final List<HeimdallDeclaration> topLevelVariables = List.unmodifiable(
    declarations.where((declaration) => declaration.node is TopLevelVariableDeclaration),
  );

  /// Individual top-level variable AST nodes whose names do not start with `_`.
  ///
  /// A mixed statement such as `int a, _b;` contributes only `a` here.
  /// Unlike [topLevelVariables], entries are per variable and are not model wrappers.
  late final List<VariableDeclaration> publicTopLevelVariableDeclarations = List.unmodifiable([
    for (final file in files) ...file.publicTopLevelVariableDeclarations,
  ]);

  /// Individual top-level variable AST nodes whose names start with `_`.
  ///
  /// A mixed statement such as `int a, _b;` contributes only `_b` here.
  /// Names are classified directly; exports and enclosing library imports are irrelevant.
  late final List<VariableDeclaration> privateTopLevelVariableDeclarations = List.unmodifiable([
    for (final file in files) ...file.privateTopLevelVariableDeclarations,
  ]);

  /// Top-level models whose own declaration syntax carries metadata.
  ///
  /// Annotations on internal members do not annotate the enclosing declaration
  /// for this filter. Annotation targets and argument types are not resolved.
  late final List<HeimdallDeclaration> annotatedDeclarations = List.unmodifiable(
    declarations.where((declaration) => declaration.node.metadata.isNotEmpty),
  );

  /// Annotated entries of [typeDeclarations], using metadata on the type itself.
  ///
  /// Typedefs and top-level functions remain excluded even if annotated.
  /// Annotations on a type's fields or methods do not qualify the type.
  late final List<HeimdallDeclaration> annotatedTypeDeclarations = List.unmodifiable(
    typeDeclarations.where((declaration) => declaration.node.metadata.isNotEmpty),
  );

  /// Original internal member AST nodes from physically declared type bodies.
  ///
  /// A multi-variable field contributes one [FieldDeclaration] node here.
  /// Use [members] for canonical models with one entry per field variable.
  /// Inherited and synthetic members are not introduced by this aggregation.
  late final List<ClassMember> classMembers = List.unmodifiable([for (final file in files) ...file.classMembers]);

  /// Written method AST nodes, including getters and setters.
  ///
  /// The collection comes from [classMembers], not method lookup, so it includes
  /// no synthetic or inherited methods and no top-level functions.
  late final List<MethodDeclaration> methods = List.unmodifiable([for (final file in files) ...file.methods]);

  /// Non-underscore method names selected from [methods].
  ///
  /// Includes getters and setters with qualifying names. Visibility of the owning
  /// type is not considered; these are written members, not an exported API.
  late final List<MethodDeclaration> publicMethods = List.unmodifiable([for (final file in files) ...file.publicMethods]);

  /// Underscore-prefixed method names selected from [methods].
  ///
  /// Includes getters and setters with qualifying names. Visibility of the owning
  /// type is not considered; these are written members, not an exported API.
  late final List<MethodDeclaration> privateMethods = List.unmodifiable([for (final file in files) ...file.privateMethods]);

  /// Entries of [methods] whose syntax is marked static.
  ///
  /// Getters and setters can qualify as well as ordinary methods.
  /// The enclosing declaration's visibility does not affect this selection.
  late final List<MethodDeclaration> staticMethods = List.unmodifiable([for (final file in files) ...file.staticMethods]);

  /// Entries of [methods] whose syntax is not marked static.
  ///
  /// Includes instance getters and setters. This does not search parent types
  /// for additional members available on an instance.
  late final List<MethodDeclaration> instanceMethods = List.unmodifiable([for (final file in files) ...file.instanceMethods]);

  /// Written field declaration AST nodes, one entry per field statement.
  ///
  /// For `int a, b;` there is one field node here and two variable entries
  /// in the appropriate variable projections. Getter/setter declarations are excluded.
  late final List<FieldDeclaration> fields = List.unmodifiable([for (final file in files) ...file.fields]);

  /// Field statements declaring at least one non-underscore variable.
  ///
  /// A statement such as `int a, _b;` appears in both this list and [privateFields].
  /// Use [publicFieldVariables] to inspect only the individual public variables.
  late final List<FieldDeclaration> publicFields = List.unmodifiable([for (final file in files) ...file.publicFields]);

  /// Field statements declaring at least one underscore-prefixed variable.
  ///
  /// This can overlap [publicFields] for multi-variable statements.
  /// Use [privateFieldVariables] when each entry must itself be a private variable.
  late final List<FieldDeclaration> privateFields = List.unmodifiable([for (final file in files) ...file.privateFields]);

  /// Individual field variable AST nodes with non-underscore names.
  ///
  /// Each variable is filtered independently of siblings in the same statement.
  /// The enclosing type may itself be private.
  late final List<VariableDeclaration> publicFieldVariables = List.unmodifiable([for (final file in files) ...file.publicFieldVariables]);

  /// Individual field variable AST nodes with underscore-prefixed names.
  ///
  /// Each variable is filtered independently; a public sibling does not exclude
  /// it. These entries share the field statement's written type and modifiers.
  late final List<VariableDeclaration> privateFieldVariables = List.unmodifiable([for (final file in files) ...file.privateFieldVariables]);

  /// Field statements whose declaration syntax is marked static.
  ///
  /// This filters whole statements, so all variables declared together remain
  /// grouped. It does not infer static status from how a name is accessed.
  late final List<FieldDeclaration> staticFields = List.unmodifiable([for (final file in files) ...file.staticFields]);

  /// Field statements not marked static in their declaration syntax.
  ///
  /// Includes the statement's full variable list. Inherited instance fields and
  /// getter-backed properties are not synthesized into this collection.
  late final List<FieldDeclaration> instanceFields = List.unmodifiable([for (final file in files) ...file.instanceFields]);

  /// Field statements whose variable list reports the `final` keyword.
  ///
  /// This follows the analyzer's `isFinal` flag, rather than a general
  /// non-writability test. Constant fields are exposed separately in [constFields].
  late final List<FieldDeclaration> finalFields = List.unmodifiable([for (final file in files) ...file.finalFields]);

  /// Field statements marked neither `final` nor `const`.
  ///
  /// Describes whether field variables can be reassigned. It does not determine
  /// whether objects stored in final or const fields contain mutable state.
  late final List<FieldDeclaration> mutableFields = List.unmodifiable([for (final file in files) ...file.mutableFields]);

  /// Field statements whose variable list reports the `const` keyword.
  ///
  /// Entries remain grouped by statement. This checks declaration syntax,
  /// not whether an initializer could be evaluated as a constant.
  late final List<FieldDeclaration> constFields = List.unmodifiable([for (final file in files) ...file.constFields]);

  /// Explicit constructor AST nodes found in declared type bodies.
  ///
  /// Implicit default constructors are not synthesized. An extension type's
  /// primary constructor is separate syntax and is not a [ConstructorDeclaration]
  /// entry in this list.
  late final List<ConstructorDeclaration> constructors = List.unmodifiable([for (final file in files) ...file.constructors]);

  /// Method and constructor AST nodes grouped per source file.
  ///
  /// Within each file, methods precede constructors; this is not a single global
  /// source-offset order. Includes accessors, but excludes field initializers
  /// as standalone entries.
  late final List<ClassMember> codeUnits = List.unmodifiable([for (final file in files) ...file.codeUnits]);

  /// Explicit constructors with no private named-constructor suffix.
  ///
  /// Unnamed constructors and non-underscore suffixes qualify, even on private
  /// enclosing types. This is constructor-name visibility, not exported access;
  /// implicit default constructors are not synthesized.
  late final List<ConstructorDeclaration> publicConstructors = List.unmodifiable([for (final file in files) ...file.publicConstructors]);

  /// Explicit named constructors whose suffix starts with an underscore.
  ///
  /// The enclosing type's visibility is not considered. An unnamed constructor
  /// of a private type still belongs to [publicConstructors] under this predicate.
  late final List<ConstructorDeclaration> privateConstructors = List.unmodifiable([for (final file in files) ...file.privateConstructors]);

  /// Explicit constructors with a written `const` keyword.
  ///
  /// This checks the declaration rather than constructor invocations. It does
  /// not classify calls that happen to occur in a constant context.
  late final List<ConstructorDeclaration> constConstructors = List.unmodifiable([for (final file in files) ...file.constConstructors]);

  /// Explicit constructors with a written `factory` keyword.
  ///
  /// Includes factory declarations represented by the analyzer. This filter
  /// does not follow a redirect to its eventual constructor target.
  late final List<ConstructorDeclaration> factoryConstructors = List.unmodifiable([for (final file in files) ...file.factoryConstructors]);

  /// Internal member AST nodes whose own declaration carries metadata.
  ///
  /// Field statements keep their annotations once regardless of variable count.
  /// The enclosing type's annotations are not inherited by this filter.
  late final List<ClassMember> annotatedMembers = List.unmodifiable([for (final file in files) ...file.annotatedMembers]);

  /// Written import, export, part and part-of directive AST nodes.
  ///
  /// Includes unresolved and malformed targets as syntax. Resolve local branches
  /// explicitly with `project.resolveDirective(directive)`; the model does not
  /// store resolved dependency results.
  late final List<Directive> dependencies = List.unmodifiable([for (final file in files) ...file.dependencies]);

  /// All written import directives in selected file order.
  ///
  /// Each conditional import remains one AST node containing its alternative
  /// branches. Entries do not imply that a target was resolved or permitted for consultation.
  late final List<ImportDirective> importDirectives = List.unmodifiable([for (final file in files) ...file.importDirectives]);

  /// All written export directives, including conditional exports.
  ///
  /// This is source syntax, not the recursively exported namespace. Imported
  /// target resolution and `show`/`hide` interpretation happen during queries.
  late final List<ExportDirective> exportDirectives = List.unmodifiable([for (final file in files) ...file.exportDirectives]);

  /// All written `part` directives, even when their target was not imported.
  ///
  /// These are directive nodes. Each source's `partUnits` instead contains the
  /// available local source models connected by those directives.
  late final List<PartDirective> partDirectives = List.unmodifiable([for (final file in files) ...file.partDirectives]);

  /// Written `part of` directives, whether URI-based or named.
  ///
  /// A named library reference is not treated as a filesystem path. Local
  /// ownership is derived from owner files' written `part` directives.
  late final List<PartOfDirective> partOfDirectives = List.unmodifiable([for (final file in files) ...file.partOfDirectives]);

  /// Import directives with at least one written `dart:` URI branch.
  ///
  /// The filter examines primary and conditional alternatives. A directive can
  /// appear in more than one URI category; no destination is resolved by this list.
  late final List<ImportDirective> dartImports = List.unmodifiable([for (final file in files) ...file.dartImports]);

  /// Import directives with at least one written `package:` URI branch.
  ///
  /// The filter examines primary and conditional alternatives. A directive can
  /// appear in more than one URI category; no destination is resolved by this list.
  late final List<ImportDirective> packageImports = List.unmodifiable([for (final file in files) ...file.packageImports]);

  late final PackageImports _packageImports = const ProjectDirectiveCollector().packageImports(files);

  /// Imports with a branch targeting the source file's own package.
  late final List<ImportDirective> internalPackageImports = _packageImports.internal;

  /// Imports with a branch targeting a different package.
  late final List<ImportDirective> externalPackageImports = _packageImports.external;

  /// Imports with a package URI branch pointing inside `src/`.
  late final List<ImportDirective> packageSrcImports = _packageImports.src;

  // Only the original directive nodes are retained. Branches and resolved
  // destinations are temporary and belong to each resolveDirective call.
  late final NamespaceDirectives<ImportDirective> _imports = const ProjectDirectiveCollector().namespaces(
    this,
    importDirectives,
  );

  late final NamespaceDirectives<ExportDirective> _exports = const ProjectDirectiveCollector().namespaces(
    this,
    exportDirectives,
  );

  late final PartDirectives _parts = const ProjectDirectiveCollector().parts(this);

  /// Imports resolved to imported local files.
  late final List<ImportDirective> resolvedImports = _imports.resolved;

  /// Local imports not resolved to imported files.
  late final List<ImportDirective> unresolvedLocalImports = _imports.unresolvedLocal;

  /// Imports that point outside the imported source set.
  late final List<ImportDirective> externalImports = _imports.external;

  /// Exports resolved to imported local files.
  late final List<ExportDirective> resolvedExports = _exports.resolved;

  /// Local exports not resolved to imported files.
  late final List<ExportDirective> unresolvedLocalExports = _exports.unresolvedLocal;

  /// Exports that point outside the imported source set.
  late final List<ExportDirective> externalExports = _exports.external;

  /// Part directives resolved to imported part files.
  late final List<PartDirective> resolvedParts = _parts.resolved;

  /// Part directives not resolved to imported part files.
  late final List<PartDirective> unresolvedParts = _parts.unresolved;

  /// Import directives with at least one written relative URI branch.
  ///
  /// The filter examines primary and conditional alternatives. A directive can
  /// appear in more than one URI category; no destination is resolved by this list.
  late final List<ImportDirective> relativeImports = List.unmodifiable([for (final file in files) ...file.relativeImports]);

  /// Relative imports with at least one branch classified as upward syntax.
  ///
  /// Classification follows the written URI, not resolved directory containment.
  /// A conditional directive may also appear in other URI-based projections.
  late final List<ImportDirective> relativeUpwardImports = List.unmodifiable([for (final file in files) ...file.relativeUpwardImports]);

  /// Relative imports with a branch spelling a sibling file, such as `a.dart`.
  ///
  /// `./a.dart` also qualifies; `child/a.dart` and upward paths do not. This is
  /// a textual path check, not proof of target existence or resolved containment.
  late final List<ImportDirective> relativeSameDirectoryImports = List.unmodifiable([for (final file in files) ...file.relativeSameDirectoryImports]);

  /// Import directives with an explicit `as` prefix.
  ///
  /// The original directive retains its prefix and conditional branches.
  /// Prefix use, name shadowing and symbol resolution are evaluated by queries.
  late final List<ImportDirective> prefixedImports = List.unmodifiable([for (final file in files) ...file.prefixedImports]);

  /// Import directives carrying the `deferred` keyword.
  ///
  /// The collection records syntax only; it does not load the library or model
  /// whether a program has called the prefix's `loadLibrary` method.
  late final List<ImportDirective> deferredImports = List.unmodifiable([for (final file in files) ...file.deferredImports]);

  /// Import directives with at least one written `show` or `hide` combinator.
  ///
  /// The original combinators are preserved on each node. This list does not
  /// resolve the names selected or hidden by them.
  late final List<ImportDirective> combinatorImports = List.unmodifiable([for (final file in files) ...file.combinatorImports]);

  /// Export directives with at least one written `dart:` URI branch.
  ///
  /// The filter examines primary and conditional alternatives. A directive can
  /// appear in more than one URI category; no destination is resolved by this list.
  late final List<ExportDirective> dartExports = List.unmodifiable([for (final file in files) ...file.dartExports]);

  /// Export directives with at least one written `package:` URI branch.
  ///
  /// The filter examines primary and conditional alternatives. A directive can
  /// appear in more than one URI category; no destination is resolved by this list.
  late final List<ExportDirective> packageExports = List.unmodifiable([for (final file in files) ...file.packageExports]);

  /// Export directives with at least one written relative URI branch.
  ///
  /// The filter examines primary and conditional alternatives. A directive can
  /// appear in more than one URI category; no destination is resolved by this list.
  late final List<ExportDirective> relativeExports = List.unmodifiable([for (final file in files) ...file.relativeExports]);

  /// Export directives with at least one written `show` or `hide` combinator.
  ///
  /// This identifies explicit namespace restrictions in source. The exported
  /// declarations are computed separately, including transitive export paths.
  late final List<ExportDirective> combinatorExports = List.unmodifiable([for (final file in files) ...file.combinatorExports]);
}
