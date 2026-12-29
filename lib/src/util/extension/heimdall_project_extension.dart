import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;

/// Explicit, stateless queries over imported project inputs.
extension HeimdallProjectQueries on HeimdallProject {
  /// Permitted namespaces registered during the primary import.
  Map<String, HeimdallPackage> get externalPackages => referenceLibraries.packages;

  /// Stateless reader facade over this project's canonical source state.
  ReferenceSourceReader get referenceLibraries => ReferenceSourceReader(packageRootPath, referenceOptions, project: this);

  /// Package owning [unit]. Throws [StateError] for another project's source.
  HeimdallPackage packageOf(HeimdallSourceFile unit) {
    if (!identical(referenceSources.sourceOf(unit.unit), unit)) {
      throw StateError('Compilation unit does not belong to this project.');
    }

    return unit.package;
  }

  /// Finds a selected unit by normalized absolute path, without filesystem reads.
  HeimdallSourceFile? unitAtPath(String path) => referenceSources.localSourceAtPath(path);

  /// Finds an imported file by path relative to [rootPath].
  ///
  /// [relativePath] is a filesystem path, not a Dart URI. Normalizes separators
  /// and `.`/`..` segments before looking up the path. Returns null if no
  /// imported file matches; this method does not read the filesystem.
  HeimdallSourceFile? fileByRelativePath(String relativePath) => unitAtPath(p.normalize(p.join(rootPath, relativePath)));

  /// Finds a top-level node's owner without materializing or searching its siblings.
  @internal
  HeimdallSourceFile unitOf(CompilationUnitMember node) {
    final unit = referenceSources.sourceOf(node);

    if (unit == null || !identical(node.parent, unit.unit)) {
      throw StateError('Declaration does not belong to this project.');
    }

    return unit;
  }

  /// Returns the canonical declaration object for an imported analyzer [node].
  ///
  /// Repeated calls for [node] return the same object. Throws [StateError] for
  /// nodes outside this snapshot. Materialized reference nodes have canonical
  /// owners too, while default rule selectors still use only validation files.
  HeimdallDeclaration declarationOf(CompilationUnitMember node) {
    final unit = unitOf(node);
    final declaration = unit.members.where((item) => identical(item.node, node)).firstOrNull;

    if (declaration == null) {
      throw StateError('Declaration does not belong to this project.');
    }

    return declaration;
  }

  /// Returns the canonical member associated with this imported snapshot.
  ///
  /// [node] must belong to an imported top-level declaration. Repeated calls
  /// return the same member and reuse its owning declaration and source file.
  /// Throws [StateError] if [node] has no owner in this snapshot.
  HeimdallMember memberOf(ClassMember node, {VariableDeclaration? variable}) {
    var selectedVariable = variable;

    if (node is FieldDeclaration) {
      if (selectedVariable == null) {
        if (node.fields.variables.length != 1) {
          throw ArgumentError('Specify a variable of a multi-variable field.');
        }

        selectedVariable = node.fields.variables.single;
      }

      if (!identical(selectedVariable.parent, node.fields)) {
        throw ArgumentError('Variable does not belong to the field.');
      }
    } else if (selectedVariable != null) {
      throw ArgumentError('Only fields have individual variables.');
    }

    final members = declarationOf(node.owner).members;
    final member = members.where((item) => identical(item.node, node) && identical(item.variable, selectedVariable)).firstOrNull;

    if (member == null) {
      throw StateError('Member does not belong to this project.');
    }

    return member;
  }

  /// Returns one canonical member per field variable, or one executable member.
  /// Syntax collections such as [classMembers] retain the original AST nodes.
  Iterable<HeimdallMember> membersOf(ClassMember node) => declarationOf(node.owner).members.where((item) => identical(item.node, node));

  /// Internal namespaces shared by all rules over this imported snapshot.
  DeclarationNamespaceIndex get declarationNamespace => DeclarationNamespaceIndex(this);

  /// Rule-independent, best-effort static types for this immutable snapshot.
  StaticTypeResolver get staticTypes => StaticTypeResolver(this);

  /// Shared visibility lookup over project and caller-configured references.
  ReferenceTypeLookup get referenceTypes => ReferenceTypeLookup(this);

  /// Uses the primary application's dependency graph for every source.
  ReferenceSourceReader referenceLibrariesFor(HeimdallSourceFile unit) {
    packageOf(unit);
    return referenceLibraries;
  }

  /// Resolves every written URI branch anew from this snapshot's inputs.
  DirectiveResolution resolveDirective(Directive directive) => const DependencyProcessor().resolve(this, directive);

  /// Returns declarations whose `relativePath` satisfies [pathPattern].
  ///
  /// [pathPattern] uses [PathMatcher.pathMatches] against paths relative to [rootPath].
  /// Returns an unmodifiable list of the project's canonical declarations.
  List<HeimdallDeclaration> declarationsInPath(String pathPattern) {
    return List.unmodifiable(declarations.where((declaration) => PathMatcher.pathMatches(declaration.relativePath, pathPattern)));
  }

  /// Returns type-reference declarations exported by [file].
  ///
  /// Includes public type declarations and aliases from the file, public
  /// declarations from `part` files, and declarations exported by local barrels,
  /// following transitive local exports and respecting `show`/`hide`
  /// combinators.
  /// [file] must come from this snapshot. Returns a unmodifiable list
  /// of the original analyzer nodes; consultation libraries are excluded.
  List<CompilationUnitMember> exportedTypeDeclarationsOf(HeimdallSourceFile file) {
    return declarationNamespace.exportedTypes(file);
  }

  /// Returns type declarations visible through a local directive.
  ///
  /// For imports and exports, applies the directive's own combinators to the
  /// exported API of the target file.
  /// [directive] must be imported into this snapshot. Combines every resolved
  /// local URI branch, deduplicates declarations and returns an unmodifiable
  /// list. Unresolved and external branches contribute no declarations.
  List<CompilationUnitMember> visibleTypeDeclarationsThrough(Directive directive) {
    return declarationNamespace.typesThrough(directive);
  }

  /// Returns type declarations visible through one resolved target branch.
  ///
  /// [directive] supplies import/export combinators; [targetFile] selects one
  /// local URI branch. Both must belong to this snapshot. Part directives also
  /// expose private declarations. The returned list is unmodifiable.
  List<CompilationUnitMember> visibleTypeDeclarationsThroughTarget(Directive directive, HeimdallSourceFile targetFile) {
    return declarationNamespace.visibleTypes(directive, targetFile);
  }
}
