import 'package:heimdall_test/src/core.dart';
import 'package:heimdall_test/src/util/extension/named_type_extension.dart';
import 'package:meta/meta.dart';

/// Lookup queries for [CompilationUnitMember] nodes.
extension CompilationUnitMemberLookupExtension on CompilationUnitMember {
  /// Follows visible type aliases to their canonical name.
  String canonicalTypeName(String typeName, HeimdallProject project) => resolveTypeName(project, typeName).name;

  /// Resolves a visible declaration, following type aliases.
  CompilationUnitMember? declarationNamed(HeimdallProject project, String typeName) => declarationModelNamed(project, typeName)?.node;

  /// Follows aliases without converting a resolved model back to syntax.
  @internal
  HeimdallDeclaration? declarationModelNamed(HeimdallProject project, String typeName) => resolveTypeName(project, typeName).model;

  /// Follows aliases in their defining namespace, including permitted libraries.
  @internal
  ({HeimdallDeclaration? model, bool ambiguous}) resolveCallType(HeimdallProject project, String reference) {
    final lookup = project.referenceTypes;
    final name = _TypeReference.parse(reference);
    var candidates = lookup.visible(this, name.name, prefix: name.prefix);
    final visited = <ReferenceTypeDeclaration>{};
    while (candidates.length == 1) {
      final current = candidates.single;
      final target = _CompilationUnitMemberExtensionSyntax._typeAliasTargetName(current.declaration);
      if (target == null) {
        return (model: current.declaration is TypeAlias && current.declaration is! ClassTypeAlias ? null : current.model, ambiguous: false);
      }
      if (!visited.add(current)) {
        return (model: null, ambiguous: true);
      }
      final next = _TypeReference.parse(target);
      final library = current.library;
      candidates = library == null
          ? lookup.visible(current.declaration, next.name, prefix: next.prefix)
          : lookup.inLibrary(library, next.name, prefix: next.prefix);
    }
    return (model: null, ambiguous: candidates.length > 1);
  }

  /// Distinguishes an ambiguous or cyclic name from an unavailable library.
  @internal
  ({String name, HeimdallDeclaration? model, bool ambiguous}) resolveTypeName(HeimdallProject project, String typeName) {
    var scope = project.unitOf(this);
    var current = typeName;
    final visited = <(HeimdallSourceFile, String)>{};

    while (visited.add((scope, current))) {
      final reference = _TypeReference.parse(current);
      final candidates = _visibleModels(project, scope, reference.prefix, reference.name).iterator;
      if (!candidates.moveNext()) {
        return (name: current, model: null, ambiguous: false);
      }

      final model = candidates.current;
      if (candidates.moveNext()) {
        return (name: current, model: null, ambiguous: true);
      }

      final target = _CompilationUnitMemberExtensionSyntax._typeAliasTargetName(model.node);
      if (target == null) {
        return (name: current, model: model.node is TypeAlias ? null : model, ambiguous: false);
      }

      current = target;
      scope = model.unit;
    }

    return (name: current, model: null, ambiguous: true);
  }

  /// Returns visible type syntax, keeping types before aliases in each file.
  List<CompilationUnitMember> visibleTypeReferenceDeclarations(
    HeimdallProject project, {
    required String? importPrefix,
    String? name,
  }) => [for (final model in _visibleModels(project, project.unitOf(this), importPrefix, name)) model.node];

  static Iterable<HeimdallDeclaration> _visibleModels(
    HeimdallProject project,
    HeimdallSourceFile scope,
    String? prefix,
    String? name,
  ) sync* {
    final seen = <HeimdallDeclaration>{};
    bool include(HeimdallDeclaration model) => (name == null || model.name == name) && seen.add(model);

    if (prefix == null) {
      for (final file in scope.libraryUnits) {
        final aliases = <HeimdallDeclaration>[];
        for (final model in file.members) {
          if (model.isTypeDeclaration && include(model)) {
            yield model;
          } else if (model.node is TypeAlias && (name == null || model.name == name)) {
            aliases.add(model);
          }
        }
        yield* aliases.where(include);
      }
      if (name != null && scope.libraryNames.contains(name)) {
        return;
      }
    }

    for (final dependency in scope.libraryDependencies.whereType<ImportDirective>()) {
      if (dependency.prefix?.name == prefix) {
        for (final model in project.declarationNamespace.typeModelsThrough(dependency, name: name)) {
          if ((prefix != null || !scope.libraryNames.contains(model.name)) && include(model)) {
            yield model;
          }
        }
      }
    }
  }

  /// Compares type names using aliases visible in this declaration.
  bool typeNamesMatch(
    String actual,
    String expected,
    HeimdallProject project,
  ) {
    return _CompilationUnitMemberExtensionSyntax._typeReferenceNamesMatch(actual, expected) ||
        _CompilationUnitMemberExtensionSyntax._typeReferenceNamesMatch(
          canonicalTypeName(actual, project),
          canonicalTypeName(expected, project),
        );
  }

  /// Tests visible, unqualified and canonical forms of a type name.
  bool typeNameMatchesWhere(
    String typeName,
    HeimdallProject project,
    bool Function(String typeName) test,
  ) {
    final canonicalName = canonicalTypeName(typeName, project);
    return test(typeName) || test(_TypeReference.parse(typeName).name) || test(canonicalName) || test(_TypeReference.parse(canonicalName).name);
  }
}

final class _TypeReference {
  const _TypeReference({required this.prefix, required this.name});

  factory _TypeReference.parse(String text) {
    final value = text.split('<').first;
    final separator = value.indexOf('.');

    if (separator < 0) {
      return _TypeReference(prefix: null, name: value);
    }

    return _TypeReference(
      prefix: value.substring(0, separator),
      name: value.substring(separator + 1),
    );
  }

  final String? prefix;
  final String name;
}

/// Stateless source operations; no computed result is retained.
abstract final class _CompilationUnitMemberExtensionSyntax {
  static String? _typeAliasTargetName(CompilationUnitMember alias) {
    if (alias is GenericTypeAlias) {
      final type = alias.type;

      if (type is NamedType) {
        return type.referenceName;
      }
    }

    return null;
  }

  static bool _typeReferenceNamesMatch(String actual, String expected) {
    if (actual == expected) {
      return true;
    }

    final actualReference = _TypeReference.parse(actual);
    final expectedReference = _TypeReference.parse(expected);
    return !expected.contains('<') && expectedReference.prefix == null && actualReference.name == expectedReference.name;
  }
}
