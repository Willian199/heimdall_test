import 'package:analyzer/source/line_info.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/mapper/processor/export.dart';
import 'package:meta/meta.dart';

/// One canonical field variable, method or constructor of a declaration.
///
/// [owner] is the top-level [HeimdallDeclaration], while [node] is its original
/// internal AST member. For `int a, b;`, two models share one field node and use
/// different [variable] values. Methods, accessors and explicit constructors
/// have a null variable and keep one model per AST node.
///
/// Executable syntax and return relationships are computed lazily. These are
/// source-owned facts; inherited lookup, inferred expression types and matches
/// for a particular rule are computed separately by utility queries.
final class HeimdallMember {
  /// Creates a canonical internal member when its owner's children are requested.
  ///
  /// [node] must be physically contained by [owner]'s declaration. A field must
  /// supply one of its own declared variables; non-fields must supply null.
  /// Violations throw [ArgumentError]. The owning declaration's lazy collection
  /// is responsible for creating and preserving each canonical wrapper.
  @internal
  HeimdallMember.imported(this.node, this.owner, this.variable) {
    if (!identical(node.owner, owner.node)) {
      throw ArgumentError('The member must belong to its declaration.');
    }

    if (node is FieldDeclaration) {
      if (!identical(variable?.parent, (node as FieldDeclaration).fields)) {
        throw ArgumentError('A field member requires one of its declared variables.');
      }
    } else if (variable != null) {
      throw ArgumentError('Only a field member can have an individual variable.');
    }
  }

  /// Original method, constructor or field declaration.
  ///
  /// Field models for sibling variables share this node, including its common
  /// written type, modifiers and annotations. Use [variable] for the specific name.
  final ClassMember node;

  /// Canonical declaration that owns this member.
  final HeimdallDeclaration owner;

  /// Individual field variable; null for executable members.
  final VariableDeclaration? variable;

  /// Written name of this individual field variable or executable member.
  late final String name = variable?.name.lexeme ?? node.syntaxName;

  /// Source location computed once, using the individual field variable's name.
  late final CharacterLocation location = owner.unit.lineInfo.getLocation(variable?.name.offset ?? node.codeOffset);

  /// One-based member line, derived from the same source location.
  late final int line = location.lineNumber;

  /// Whether this member is a field variable.
  late final bool isField = node.isField;

  /// Whether this member is a method or accessor.
  late final bool isMethod = node.isMethod;

  /// Whether this member is an explicit constructor.
  late final bool isConstructor = node.isConstructor;

  /// Whether the written member is static.
  late final bool isStatic = node.isStatic;

  /// Whether the field statement has the `final` modifier.
  late final bool isFinal = node.isFinal;

  /// Whether the field statement has the `late` modifier.
  /// True for both `late` and `late final`, with or without an initializer.
  /// Methods, accessors and constructors return false.
  late final bool isLate = node.isLate;

  /// Whether the field or constructor has the `const` modifier.
  late final bool isConst = node.isConst;

  /// Whether this is a written factory constructor.
  late final bool isFactory = node.isFactory;

  /// Whether this individual member's name starts with an underscore.
  late final bool isPrivate = name.startsWith('_');

  /// Whether this individual member has a public name.
  late final bool isPublic = !isPrivate;

  /// Written method return type or field type, without inference or resolution.
  late final String? type = node.explicitTypeName;

  /// Immutable executable parameters in their original declaration order.
  late final List<FormalParameter> parameters = node.parameters;

  /// Written names derived once from this member's parameters.
  late final Set<String> parameterNames = Set.unmodifiable(parameters.map((parameter) => parameter.name?.lexeme).whereType<String>());

  /// Original annotation nodes, copied into one immutable collection.
  late final List<Annotation> annotationNodes = node.annotationNodes;

  /// Written annotation names derived from the same annotation collection.
  late final List<String> annotations = List.unmodifiable(annotationNodes.map((annotation) => annotation.name.name));

  /// Executable roots written on this member, including defaults and initializers.
  ///
  /// A field model includes only its own variable initializer, if present.
  /// A method contributes its parameter list and body; a constructor also
  /// contributes explicit initializers. Roots retain nested syntax, but do not
  /// include annotations outside those roots or synthesize implicit bodies.
  late final List<AstNode> executableRoots = List.unmodifiable(variable == null ? node.executableSyntaxRoots : [?variable!.initializer]);

  /// Original expressions within this member's executable roots.
  ///
  /// Visits only [executableRoots], avoiding a scan of every expression in [owner]
  /// for each member. Nested closures remain included; sibling field initializers
  /// and outside metadata are excluded. The original AST nodes are preserved.
  late final List<Expression> executableExpressions = const DeclarationProcessor().collectExpressionsIn(executableRoots);

  /// Immutable return relationships produced from one shared return traversal.
  ///
  /// Methods and accessors are analyzed for list-field returns and same-name
  /// parameters forwarded to returned owner constructors. Nested functions and
  /// explicit throw paths are excluded. Fields and constructors produce empty
  /// sets; these projections do not infer return types or execute method bodies.
  late final MemberReturnAnalysis returnAnalysis = const MemberProcessor().analyzeReturns(this);
}
