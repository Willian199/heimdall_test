import 'package:analyzer/source/line_info.dart';
import 'package:heimdall_test/heimdall_test.dart';

/// Direct syntax queries for parsed member nodes, without imported context.
///
/// Imported members retain fixed metadata, classifications and allocating
/// projections in [HeimdallMember]'s `late final` fields. These queries also
/// serve temporary external AST nodes that have no canonical member model
/// and do not retain their results.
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

  /// Whether this field has the written `late` modifier.
  bool get isLate => this is FieldDeclaration && (this as FieldDeclaration).fields.lateKeyword != null;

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
