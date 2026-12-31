import 'package:analyzer/source/line_info.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';

/// Direct syntax access, also available for transient consultation nodes.
///
/// Imported declarations retain all fixed metadata, including names, visibility,
/// classification, modifiers, locations and collections, in
/// [HeimdallDeclaration]'s `late final` fields. These AST-only queries remain
/// stateless for external nodes without a canonical declaration model; rules
/// evaluating imported declarations use the model's fields instead.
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
  int get constructorCount => countConstructors(constructors);

  /// Total number of parameters across declared constructors.
  int get constructorParameterCount => countConstructorParameters(constructors);

  /// Includes the primary constructor outside the extension type's body.
  @internal
  int countConstructors(List<ConstructorDeclaration> bodyConstructors) {
    final primaryCount = this is ExtensionTypeDeclaration ? 1 : 0;

    return bodyConstructors.length + primaryCount;
  }

  /// Uses the supplied body projection so imported models can reuse it.
  @internal
  int countConstructorParameters(Iterable<ConstructorDeclaration> bodyConstructors) {
    var count = 0;

    if (this case final ExtensionTypeDeclaration extensionType) {
      final primary = extensionType.extensionTypePrimaryConstructor;
      count += primary.formalParameters.parameters.length;
    }

    for (final constructor in bodyConstructors) {
      count += constructor.parameters.parameters.length;
    }

    return count;
  }

  /// Method declarations owned by this declaration.
  List<MethodDeclaration> get methods => List.unmodifiable(syntaxMembers.whereType<MethodDeclaration>());

  /// Field declarations owned by this declaration.
  List<FieldDeclaration> get fields => List.unmodifiable(syntaxMembers.whereType<FieldDeclaration>());

  /// Individual field variables owned by this declaration.
  List<VariableDeclaration> get fieldVariables => List.unmodifiable(fields.expand((field) => field.fields.variables));

  /// Declared instance names, excluding constructors and static members.
  Set<String> get instanceMemberNames => Set.unmodifiable({
    for (final method in methods)
      if (!method.isStatic) method.name.lexeme,
    for (final field in fields)
      if (!field.isStatic)
        for (final variable in field.fields.variables) variable.name.lexeme,
  });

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
