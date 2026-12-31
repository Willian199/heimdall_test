import 'package:analyzer/source/line_info.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/mapper/processor/export.dart';
import 'package:meta/meta.dart';

/// One top-level declaration and its canonical internal members.
///
/// [node] can be a class-like type, typedef, function, accessor or variable
/// statement. [unit] identifies its physical source. A variable statement with
/// several names still has one declaration model; internal field variables are
/// represented separately by [HeimdallMember].
///
/// Source-owned metadata and collections are immutable and computed lazily.
/// Stateless syntax queries remain available for external AST nodes through
/// utility extensions. Destinations, inferred types and rule-specific dependency
/// results are not retained here.
final class HeimdallDeclaration {
  /// Creates a declaration whose canonical children are collected on first use.
  ///
  /// [node] must have [unit]'s AST as its root, otherwise [ArgumentError] is thrown.
  /// The source model's lazy collector calls this once per top-level node, so
  /// queries can recover the same model without storing a node-to-model index.
  @internal
  HeimdallDeclaration.imported(this.node, this.unit) {
    if (!identical(node.root, unit.unit)) {
      throw ArgumentError('The declaration must belong to its source unit.');
    }
  }

  /// Original top-level analyzer declaration.
  final CompilationUnitMember node;

  /// Parsed unit that owns the declaration and its source locations.
  final HeimdallSourceFile unit;

  /// Written declaration name, including names in a top-level variable statement.
  late final String name = node.syntaxName;

  /// Source location calculated once from the declaration's code offset.
  late final CharacterLocation location = unit.lineInfo.getLocation(node.codeOffset);

  /// One-based declaration line, derived from the same source location.
  late final int line = location.lineNumber;

  /// Whether the written name is private or this is an unnamed extension.
  late final bool isPrivate = node.isPrivate;

  /// Whether the declaration is public according to its written syntax.
  late final bool isPublic = !isPrivate;

  /// Whether this declaration is an enum.
  late final bool isEnum = node.isEnum;

  /// Whether this declaration is a mixin.
  late final bool isMixin = node.isMixin;

  /// Whether this declaration is an extension.
  late final bool isExtension = node.isExtension;

  /// Whether this declaration is an extension type.
  late final bool isExtensionType = node.isExtensionType;

  /// Whether class rules treat this declaration as a type.
  late final bool isTypeDeclaration = node.isTypeDeclaration;

  /// Whether the declaration has a written `abstract` modifier.
  late final bool isAbstract = node.isAbstract;

  /// Whether the declaration has a written `sealed` modifier.
  late final bool isSealed = node.isSealed;

  /// Whether the declaration has a written `base` modifier.
  late final bool isBase = node.isBase;

  /// Whether the declaration has a written `interface` modifier.
  late final bool isInterface = node.isInterface;

  /// Whether the declaration has a written `final` modifier.
  late final bool isFinal = node.isFinal;

  /// Original annotation nodes in one immutable source-owned collection.
  late final List<Annotation> annotationNodes = List.unmodifiable(node.metadata);

  /// Written annotation names derived from the same annotation collection.
  late final List<String> annotations = List.unmodifiable(annotationNodes.map((annotation) => annotation.name.name));

  /// Generic parameters written on this declaration, in source order.
  ///
  /// Keeps the original AST nodes in one immutable collection. Enclosing scopes
  /// and inferred bindings are excluded.
  late final List<TypeParameter> declaredTypeParameters = node.declaredTypeParameters;

  /// Written superclass, mixin, interface and `on` constraint types.
  ///
  /// Keeps the original AST nodes in declaration order. Implicit inheritance
  /// and inferred arguments are not synthesized.
  late final List<NamedType> declaredParentTypes = node.declaredParentTypes;

  /// Written parents in member lookup order, derived from [declaredParentTypes].
  ///
  /// Last-applied mixins precede the superclass, interfaces and `on` constraints.
  /// Retains the original AST nodes without resolving or substituting types.
  late final List<NamedType> memberLookupParentTypes = List.unmodifiable([
    ...declaredParentTypes.reversed.where((type) => type.parent is WithClause),
    ...declaredParentTypes.where((type) => type.parent is ExtendsClause || type.parent is ClassTypeAlias),
    ...declaredParentTypes.where((type) => type.parent is ImplementsClause || type.parent is MixinOnClause),
  ]);

  /// Written body members, retaining one AST node per field statement.
  ///
  /// This syntax-only collection does not create canonical [HeimdallMember]s.
  /// Declarations without a member body expose an empty immutable list.
  late final List<ClassMember> syntaxMembers = List.unmodifiable(node.syntaxMembers);

  /// Explicit constructors in their original body order.
  late final List<ConstructorDeclaration> constructors = List.unmodifiable(syntaxMembers.whereType<ConstructorDeclaration>());

  /// The primary constructor is outside the body of an extension type.
  @internal
  late final PrimaryConstructorDeclaration? primaryConstructor = switch (node) {
    ExtensionTypeDeclaration(:final extensionTypePrimaryConstructor) => extensionTypePrimaryConstructor,
    _ => null,
  };

  /// All written constructors in source order, without implicit defaults.
  @internal
  late final List<WrittenConstructor> writtenConstructors = const DeclarationProcessor().collectConstructors(this);

  /// Names shared by invocation and return queries. Implicit constructors
  /// remain a decision of the individual query.
  @internal
  late final Set<String> writtenConstructorNames = writtenConstructors.isEmpty
      ? const {}
      : Set.unmodifiable(writtenConstructors.map((constructor) => constructor.name));

  /// Constructor count, including an extension type's primary constructor.
  late final int constructorCount = node.countConstructors(constructors);

  /// Parameter count across explicit and extension-type primary constructors.
  late final int constructorParameterCount = node.countConstructorParameters(constructors);

  /// Written methods and accessors in their original body order.
  late final List<MethodDeclaration> methods = List.unmodifiable(syntaxMembers.whereType<MethodDeclaration>());

  /// Written field statements, including statements with multiple variables.
  late final List<FieldDeclaration> fields = List.unmodifiable(syntaxMembers.whereType<FieldDeclaration>());

  /// Individual field variables derived from the same field collection.
  late final List<VariableDeclaration> fieldVariables = List.unmodifiable(fields.expand((field) => field.fields.variables));

  /// Written fields and explicit accessors, including static properties.
  late final Set<String> declaredPropertyNames = Set.unmodifiable({
    for (final variable in fieldVariables) variable.name.lexeme,
    for (final method in methods)
      if (method.isGetter || method.isSetter) method.name.lexeme,
  });

  /// Local value names that can shadow a type or an import prefix.
  late final Set<String> declaredValueNames = Set.unmodifiable({
    for (final variable in fieldVariables) variable.name.lexeme,
    for (final method in methods) method.name.lexeme,
  });

  /// Names of declared instance methods, accessors and individual field variables.
  ///
  /// Excludes constructors, static members and inherited or implicit members.
  late final Set<String> instanceMemberNames = Set.unmodifiable({
    for (final method in methods)
      if (!method.isStatic) method.name.lexeme,
    for (final field in fields)
      if (!field.isStatic)
        for (final variable in field.fields.variables) variable.name.lexeme,
  });

  /// Canonical internal members, including each individual field variable.
  ///
  /// Follows the body's member order, splitting multi-variable field statements
  /// into one wrapper per variable. Methods and constructors keep one wrapper per
  /// node. Declarations without a member body, such as functions, yield an empty
  /// list. No inherited or implicit members are synthesized.
  late final List<HeimdallMember> members = const SourceMemberCollector().collectMembers(this);

  /// All executable parameter occurrences, excluding nested type signatures.
  ///
  /// Includes executable parameters inside nested methods, local functions and
  /// closures belonging to this declaration. Parameters that only describe a
  /// function type, such as `void Function(int x)`, are excluded from the result.
  late final List<FormalParameter> executableParameters = const ExecutableParameterCollector().collect(node);

  /// Written references and their lexical shadowing, shared by rule queries.
  ///
  /// Records supported type, annotation and expression-name occurrences with
  /// their written prefix. Shadowing reflects declaration-local syntax only;
  /// library-level names, import combinators and destination identity are handled
  /// later by dependency queries, not embedded in these occurrences.
  late final List<DeclarationReferenceOccurrence> declarationReferences = const DeclarationReferenceCollector().collect(node);

  /// Written value accesses shared by all dependency queries.
  ///
  /// Includes supported identifier/call occurrences with read/write context.
  /// A prefix can be a package-import alias or a local receiver at this stage;
  /// name binding and whether it denotes a top-level symbol remain query work.
  late final List<ValueReferenceOccurrence> valueReferences = ValueReferenceCollector.collectOccurrences(expressions);

  /// Written receiver accesses, without extension applicability results.
  ///
  /// Captures supported method/property, operator and index accesses that might
  /// use an extension. The receiver expression is preserved, but its type and
  /// the extension chosen for it depend on the later evaluation context.
  late final List<ExtensionAccessOccurrence> extensionAccesses = ExtensionAccessCollector.collectAccesses(expressions);

  /// Source expressions collected once, including closures and annotations.
  ///
  /// Traverses the whole declaration in AST visitor order and keeps the original
  /// expression nodes. A class declaration therefore includes expressions in
  /// its members; this is broader than one [HeimdallMember]'s executable roots.
  late final List<Expression> expressions = const DeclarationProcessor().collectExpressions(node);
}
