import 'package:analyzer/source/line_info.dart';
import 'package:heimdall_test/heimdall_test.dart';

/// One imported declaration and the source file that owns its analyzer node.
///
/// The project creates and reuses these objects. Declarations from the same
/// file share its source text, line information and indexes without copying.
final class HeimdallDeclaration {
  /// Associates the original analyzer [node] with its imported [file].
  /// [node] must be a top-level declaration from [file]. The project creates
  /// canonical instances, so callers normally obtain these through selections.
  const HeimdallDeclaration(this.node, this.file);

  /// Original analyzer node, used for visitors and specific declaration types.
  final CompilationUnitMember node;

  /// Source file shared with every other declaration in the same file.
  final HeimdallSourceFile file;

  /// Human-readable declaration name.
  String get name => node.name;

  /// Absolute path of the source file.
  String get sourcePath => file.absolutePath;

  /// Source path relative to the imported root.
  String get relativePath => file.relativePath;

  /// One-based line where the declaration starts.
  int get line => location.lineNumber;

  /// Source location where the declaration starts.
  CharacterLocation get location => file.lineInfo.getLocation(node.codeOffset);

  /// Source location for [sourceOffset] inside this declaration's file.
  /// [sourceOffset] is zero-based within the complete file; returned line and
  /// column numbers are one-based.
  ({int line, int column}) sourceLocationAt(int sourceOffset) {
    final location = file.lineInfo.getLocation(sourceOffset);
    return (line: location.lineNumber, column: location.columnNumber);
  }

  /// Annotation type names declared on this node.
  List<String> get annotations => node.annotations;

  /// Annotation nodes declared on this node.
  List<Annotation> get annotationNodes => node.annotationNodes;

  /// Members declared in this declaration's body.
  List<ClassMember> get members => node.members;

  /// Constructor declarations owned by this declaration.
  List<ConstructorDeclaration> get constructors => node.constructors;

  /// Number of constructors, including an extension type's primary constructor.
  int get constructorCount => node.constructorCount;

  /// Total parameter count across declared constructors.
  int get constructorParameterCount => node.constructorParameterCount;

  /// Method declarations owned by this declaration.
  List<MethodDeclaration> get methods => node.methods;

  /// Field declarations owned by this declaration.
  List<FieldDeclaration> get fields => node.fields;

  /// Individual field variables owned by this declaration.
  List<VariableDeclaration> get fieldVariables => node.fieldVariables;

  /// Whether the declaration is private or an unnamed extension.
  bool get isPrivate => node.isPrivate;

  /// Whether the declaration is public.
  bool get isPublic => node.isPublic;

  /// Whether the node declares an enum.
  bool get isEnum => node.isEnum;

  /// Whether the node declares a mixin.
  bool get isMixin => node.isMixin;

  /// Whether the node declares an extension.
  bool get isExtension => node.isExtension;

  /// Whether the node declares an extension type.
  bool get isExtensionType => node.isExtensionType;

  /// Whether class rules treat the declaration as a type.
  bool get isTypeDeclaration => node.isTypeDeclaration;

  /// Whether the declaration has the abstract modifier.
  bool get isAbstract => node.isAbstract;

  /// Whether the declaration has the sealed modifier.
  bool get isSealed => node.isSealed;

  /// Whether the declaration has the base modifier.
  bool get isBase => node.isBase;

  /// Whether the declaration has the interface modifier.
  bool get isInterface => node.isInterface;

  /// Whether the declaration has the final modifier.
  bool get isFinal => node.isFinal;
}

/// Adds Heimdall convenience metadata to [CompilationUnitMember].
///
/// The declaration remains the real analyzer node. This extension only exposes
/// common syntax helpers such as name, line, annotations, members, and Dart
/// modifiers. Imported source paths are exposed by [HeimdallDeclaration].
///
/// Example:
/// ```dart
/// final services = project.declarations.where(
///   (declaration) => declaration.name.endsWith('Service'),
/// );
/// ```
extension HeimdallDeclarationSyntax on CompilationUnitMember {
  /// Human-readable declaration name.
  ///
  /// For classes, mixins, enums, aliases, and functions this returns the
  /// declared name. For declarations not handled explicitly, it returns a short
  /// source-based representation.
  String get name => syntaxName;

  /// One-based line where the declaration starts.
  int get line => location.lineNumber;

  /// Analyzer source location where the declaration starts.
  CharacterLocation get location => (root as CompilationUnit).lineInfo.getLocation(codeOffset);

  /// Source location for [sourceOffset] inside the declaration file.
  ({int line, int column}) sourceLocationAt(int sourceOffset) {
    final location = (root as CompilationUnit).lineInfo.getLocation(sourceOffset);
    return (line: location.lineNumber, column: location.columnNumber);
  }

  /// Annotation type names declared on this node.
  List<String> get annotations => List.unmodifiable(metadata.map((annotation) => annotation.name.name));

  /// Annotation nodes declared on this node.
  List<Annotation> get annotationNodes => List.unmodifiable(metadata);

  /// Members declared in the declaration body, when it has one.
  ///
  /// Returns an empty list for nodes without members, such as top-level
  /// functions.
  List<ClassMember> get members => List.unmodifiable(syntaxMembers);

  /// Constructor declarations owned by this declaration.
  List<ConstructorDeclaration> get constructors => List.unmodifiable(syntaxMembers.whereType<ConstructorDeclaration>());

  /// Number of declared constructors, including an extension type's primary constructor.
  int get constructorCount => constructors.length + (this is ExtensionTypeDeclaration ? 1 : 0);

  /// Total number of parameters across declared constructors.
  int get constructorParameterCount =>
      constructors.fold<int>(0, (count, constructor) => count + constructor.parameters.parameters.length) +
      (this is ExtensionTypeDeclaration ? (this as ExtensionTypeDeclaration).extensionTypePrimaryConstructor.formalParameters.parameters.length : 0);

  /// Method declarations owned by this declaration.
  List<MethodDeclaration> get methods => List.unmodifiable(syntaxMembers.whereType<MethodDeclaration>());

  /// Field declarations owned by this declaration.
  List<FieldDeclaration> get fields => List.unmodifiable(syntaxMembers.whereType<FieldDeclaration>());

  /// Individual field variables owned by this declaration.
  List<VariableDeclaration> get fieldVariables => List.unmodifiable(fields.expand((field) => field.fields.variables));

  /// `true` when the name starts with `_` or an extension has no name.
  bool get isPrivate => name.startsWith('_') || this is ExtensionDeclaration && (this as ExtensionDeclaration).name == null;

  /// `true` when the name does not start with `_`.
  bool get isPublic => !isPrivate;

  /// `true` for [EnumDeclaration].
  bool get isEnum => this is EnumDeclaration;

  /// `true` for [MixinDeclaration].
  bool get isMixin => this is MixinDeclaration;

  /// `true` for [ExtensionDeclaration].
  bool get isExtension => this is ExtensionDeclaration;

  /// `true` for [ExtensionTypeDeclaration].
  bool get isExtensionType => this is ExtensionTypeDeclaration;

  /// `true` for declarations that `Heimdall.classes()` treats as types.
  ///
  /// In Dart, this includes classes, mixins, enums, extensions, and extension
  /// types, including named mixin applications (class aliases).
  bool get isTypeDeclaration =>
      this is ClassDeclaration ||
      this is ClassTypeAlias ||
      this is MixinDeclaration ||
      this is EnumDeclaration ||
      this is ExtensionDeclaration ||
      this is ExtensionTypeDeclaration;

  /// `true` for classes with the `abstract` modifier.
  bool get isAbstract => switch (this) {
    ClassDeclaration(:final abstractKeyword) || ClassTypeAlias(:final abstractKeyword) => abstractKeyword != null,
    _ => false,
  };

  /// `true` for classes with the `sealed` modifier.
  bool get isSealed => switch (this) {
    ClassDeclaration(:final sealedKeyword) || ClassTypeAlias(:final sealedKeyword) => sealedKeyword != null,
    _ => false,
  };

  /// `true` for classes or mixins with the `base` modifier.
  bool get isBase => switch (this) {
    ClassDeclaration(:final baseKeyword) || ClassTypeAlias(:final baseKeyword) || MixinDeclaration(:final baseKeyword) => baseKeyword != null,
    _ => false,
  };

  /// `true` for classes with the `interface` modifier.
  bool get isInterface => switch (this) {
    ClassDeclaration(:final interfaceKeyword) || ClassTypeAlias(:final interfaceKeyword) => interfaceKeyword != null,
    _ => false,
  };

  /// `true` for classes with the `final` modifier.
  bool get isFinal => switch (this) {
    ClassDeclaration(:final finalKeyword) || ClassTypeAlias(:final finalKeyword) => finalKeyword != null,
    _ => false,
  };
}
