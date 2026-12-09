import 'package:analyzer/source/line_info.dart';
import 'package:heimdall_test/heimdall_test.dart';

/// One imported member retaining its original analyzer node and declaration.
/// Source context and lazy indexes belong to this object and its project.
final class HeimdallMember {
  /// Associates the original analyzer node with its imported declaration.
  ///
  /// [node] must be declared inside [declaration]. Source paths and line
  /// information come from the declaration's file; neither is copied into the
  /// AST. Prefer `project.memberOf(node)` to reuse the canonical member object.
  HeimdallMember(this.node, this.declaration, {VariableDeclaration? variable})
    : variable =
          variable ??
          (node is FieldDeclaration
              ? node.fields.variables.length == 1
                    ? node.fields.variables.single
                    : throw ArgumentError('A multi-variable field requires an individual variable.')
              : null) {
    if (this.variable != null && (node is! FieldDeclaration || !(node as FieldDeclaration).fields.variables.contains(this.variable))) {
      throw ArgumentError('The variable must belong to the supplied field declaration.');
    }
  }

  /// Original analyzer member node.
  final ClassMember node;

  /// Individual field variable, or null for methods and constructors.
  /// The original shared [FieldDeclaration] remains available through [node].
  final VariableDeclaration? variable;

  /// Imported declaration and shared source file owning this member.
  final HeimdallDeclaration declaration;

  /// Human-readable member name.
  ///
  /// Each variable in a field declaration has its own member and name.
  String get name => variable?.name.lexeme ?? node.name;

  /// One-based line where the member starts.
  int get line => location.lineNumber;

  /// Analyzer source location where the member starts.
  CharacterLocation get location => declaration.file.lineInfo.getLocation(variable?.name.offset ?? node.codeOffset);

  /// Source location for [sourceOffset] inside the member file.
  /// [sourceOffset] is zero-based within the whole file, not relative to this
  /// member. The returned line and column are one-based.
  ({int line, int column}) sourceLocationAt(int sourceOffset) {
    final location = declaration.file.lineInfo.getLocation(sourceOffset);
    return (line: location.lineNumber, column: location.columnNumber);
  }

  /// Declaration that owns this member.
  CompilationUnitMember get owner => declaration.node;

  /// Name of the declaration that owns this member.
  String get ownerName => owner.name;

  /// Absolute path of the source file.
  String get sourcePath => declaration.sourcePath;

  /// Path relative to the imported root.
  String get relativePath => declaration.relativePath;

  /// Textual method return type or field type, when available.
  String? get type => node.type;

  /// Parameters declared by executable members.
  late final List<FormalParameter> parameters = node.parameters;

  /// AST roots that can contain executable references inside this member.
  /// Includes parameter defaults, constructor initializers, and bodies.
  late final List<AstNode> executableRoots = variable == null ? node.executableRoots : [?variable!.initializer];

  /// Cached expressions in this member's executable roots.
  late final List<Expression> executableExpressions = ExecutableAstIndex(executableRoots).expressions;

  /// Cached names of this member's parameters.
  late final Set<String> parameterNames = Set.unmodifiable(parameters.map((parameter) => parameter.name?.lexeme).whereType<String>());

  /// Direct field entries in returned list literals, excluding shadowed locals.
  late final Set<String> returnedListFieldNames = _relationshipIndex?.returnedListFields ?? const {};

  /// Direct field names included in every returned list of this member.
  late final Set<String> returnedListFieldNamesInEveryReturn = _relationshipIndex?.returnedListFieldsInEveryReturn ?? const {};

  /// Matching parameters forwarded to named arguments of a returned
  /// constructor in every return of this method.
  late final Set<String> forwardedConstructorFieldNames = isMethod
      ? ReturnedConstructorParameterIndex(executableRoots, owner: owner, parameterNames: parameterNames).fieldsUpdatedInEveryReturn
      : const {};

  late final MemberRelationshipIndex? _relationshipIndex = isMethod ? MemberRelationshipIndex(executableRoots) : null;

  /// `true` for [FieldDeclaration].
  bool get isField => node.isField;

  /// `true` for [MethodDeclaration].
  bool get isMethod => node.isMethod;

  /// `true` for [ConstructorDeclaration].
  bool get isConstructor => node.isConstructor;

  /// `true` for static fields or methods.
  bool get isStatic => node.isStatic;

  /// `true` for fields declared as `final`.
  bool get isFinal => node.isFinal;

  /// `true` for fields or constructors declared as `const`.
  bool get isConst => node.isConst;

  /// `true` for factory constructors.
  bool get isFactory => node.isFactory;

  /// Annotation type names declared on this member.
  late final List<String> annotations = node.annotations;

  /// Annotation nodes declared on this member.
  late final List<Annotation> annotationNodes = node.annotationNodes;

  /// `true` when the name starts with `_`.
  bool get isPrivate => name.startsWith('_');

  /// `true` when the name does not start with `_`.
  bool get isPublic => !isPrivate;
}

/// Syntax queries that work on parsed and consultation ASTs alike.
extension HeimdallMemberSyntax on ClassMember {
  /// Human-readable member name.
  String get name => syntaxName;

  /// Location of this member in its compilation unit.
  CharacterLocation get location => (root as CompilationUnit).lineInfo.getLocation(codeOffset);

  /// One-based source line.
  int get line => location.lineNumber;

  /// Location for an offset in the same source file.
  ({int line, int column}) sourceLocationAt(int sourceOffset) {
    final location = (root as CompilationUnit).lineInfo.getLocation(sourceOffset);
    return (line: location.lineNumber, column: location.columnNumber);
  }

  /// Enclosing top-level declaration.
  /// Throws [StateError] if this node is detached from a declaration.
  CompilationUnitMember get owner {
    for (var ancestor = parent; ancestor != null; ancestor = ancestor.parent) {
      if (ancestor is CompilationUnitMember) {
        return ancestor;
      }
    }
    throw StateError('ClassMember has no enclosing declaration.');
  }

  /// Owning declaration's name.
  String get ownerName => owner.name;

  /// Explicit return type or field type.
  String? get type => explicitTypeName;

  /// Parameters of an executable member.
  List<FormalParameter> get parameters => List.unmodifiable(formalParameters);

  /// Roots containing executable references.
  List<AstNode> get executableRoots => List.unmodifiable(executableSyntaxRoots);

  /// Whether this is a field declaration.
  bool get isField => this is FieldDeclaration;

  /// Whether this is a method declaration.
  bool get isMethod => this is MethodDeclaration;

  /// Whether this is a constructor declaration.
  bool get isConstructor => this is ConstructorDeclaration;

  /// Whether this field or method is static.
  bool get isStatic => switch (this) {
    FieldDeclaration(:final isStatic) || MethodDeclaration(:final isStatic) => isStatic,
    _ => false,
  };

  /// Whether this field is final.
  bool get isFinal => this is FieldDeclaration && (this as FieldDeclaration).fields.isFinal;

  /// Whether this field or constructor is const.
  bool get isConst => switch (this) {
    FieldDeclaration(:final fields) => fields.isConst,
    ConstructorDeclaration(:final constKeyword) => constKeyword != null,
    _ => false,
  };

  /// Whether this constructor is a factory.
  bool get isFactory => this is ConstructorDeclaration && (this as ConstructorDeclaration).factoryKeyword != null;

  /// Annotation type names.
  List<String> get annotations => List.unmodifiable(metadata.map((annotation) => annotation.name.name));

  /// Annotation nodes.
  List<Annotation> get annotationNodes => List.unmodifiable(metadata);

  /// Whether the member name starts with an underscore.
  bool get isPrivate => name.startsWith('_');

  /// Whether the member name is public.
  bool get isPublic => !isPrivate;
}
