import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:meta/meta.dart';

/// Syntax shared by primary and body constructors. The unnamed constructor
/// uses the DSL spelling `new`. Offsets point at the original source tokens.
@internal
typedef WrittenConstructor = ({
  AstNode node,
  String name,
  int? nameOffset,
  int? constOffset,
  int? factoryOffset,
  FormalParameterList parameters,
});

/// One written value access; the destination remains a per-query decision.
///
/// `reference` is the accessed identifier; `prefix` is the written leading
/// identifier in a supported prefixed access, or null for an unqualified name.
/// A prefix is not yet classified as an import alias or a local receiver.
/// `read` and `write` come from AST getter/setter context and can both be true
/// for an update. No resolved symbol or inferred value type is stored here.
typedef ValueReferenceOccurrence = ({SimpleIdentifier reference, SimpleIdentifier? prefix, bool read, bool write});

/// Written receiver access with no resolved extension or inferred type.
///
/// `node` is the access expression and `receiver` is its effective target,
/// including cascade targets. `name` is the member/operator spelling, with index
/// operations represented as `[]` or `[]=`. `read`/`write` distinguish access
/// context and `nullAware` records the written null-aware form. A single index
/// update can produce separate read and write records for the same node.
typedef ExtensionAccessOccurrence = ({Expression node, Expression receiver, String name, bool read, bool write, bool nullAware});

/// Immutable writes belonging to one lexical binding.
///
/// `binding` is the original local/parameter declaration node found syntactically,
/// not just its name; equal names in nested scopes remain separate bindings.
/// `positions` contains supported write-expression end offsets in input order.
/// These offsets are evidence for promotion invalidation, not promoted types or
/// precomputed answers about whether a write affects a particular reference.
typedef BindingWrites = ({AstNode binding, List<int> positions});

/// Immutable projections from the same member return collection.
///
/// `returnedListFields` is the union of supported field references in returned
/// list literals. `returnedListFieldsInEveryReturn` keeps fields guaranteed by
/// each collected return, accounting for supported conditional list elements.
/// `forwardedConstructorFields` keeps same-name parameters forwarded to named
/// arguments of an owner constructor in every collected return.
///
/// Unsupported return values contribute no fields; no collected returns yields
/// empty sets. Collection excludes nested functions and explicit throw paths.
/// This is a syntax analysis, not a complete control-flow or semantic field proof:
/// implicit fall-through paths are not added as synthetic returns.
typedef MemberReturnAnalysis = ({
  Set<String> returnedListFields,
  Set<String> returnedListFieldsInEveryReturn,
  Set<String> forwardedConstructorFields,
});

/// Position-oriented syntax metadata collected for one parsed source model.
///
/// `nodes` pairs original AST nodes with depth, sorted by offset then depth;
/// the compilation-unit root has depth zero. `tokens` follows the code token
/// chain without synthetic or EOF tokens. `anchors` contains top-level/member
/// declarations, directives and formal parameters, sorted by code offset.
/// All lists are immutable, while their original AST/token objects remain shared.
@internal
typedef SyntaxLocations = ({List<({AstNode node, int depth})> nodes, List<Token> tokens, List<AstNode> anchors});

/// One written type or expression reference with only syntactic shadowing.
///
/// `node` identifies the occurrence, `name` is its unqualified spelling and
/// `prefix` is the written import/receiver prefix when supported. `isExpression`
/// selects value-name rather than type-name shadowing rules. `shadowed` records
/// the declaration-local lexical/member scopes observed during traversal;
/// library-level shadowing and imported destination identity are resolved later.
typedef DeclarationReferenceOccurrence = ({AstNode node, String name, String? prefix, bool isExpression, bool shadowed});
