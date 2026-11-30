import 'package:heimdall_test/heimdall_test.dart';

/// File-level library information shared by every declaration in that file.
final class LibraryScope {
  LibraryScope._(this.files, this.dependencies);

  /// Files sharing the library, starting with the requested source file.
  final List<HeimdallSourceFile> files;

  /// Imports and parts visible from this source file.
  final List<Directive> dependencies;

  /// Local types in this library scope, never a project-wide name registry.
  /// Keep all declaration identities for a name rather than choosing one.
  late final Map<String, List<CompilationUnitMember>> typesByName = _indexTypes();

  /// Cached local type and alias names from the imported file collections.
  late final Set<String> typeNames = Set.unmodifiable(typesByName.keys);

  Map<String, List<CompilationUnitMember>> _indexTypes() {
    final types = <String, List<CompilationUnitMember>>{};
    for (final file in files) {
      for (final declaration in [...file.typeDeclarations, ...file.typeAliases]) {
        (types[declaration.name] ??= []).add(declaration);
      }
    }
    return Map.unmodifiable({for (final entry in types.entries) entry.key: List<CompilationUnitMember>.unmodifiable(entry.value)});
  }

  /// Cached local function, accessor, and individual variable names.
  late final Set<String> valueNames = Set.unmodifiable({
    for (final file in files) ...file.topLevelValueNames,
  });

  /// All local names that can shadow an unprefixed import.
  late final Set<String> names = Set.unmodifiable({...typeNames, ...valueNames});
}

/// Cached library scopes derived from the importer's resolved directives.
final class LibraryScopeIndex {
  /// Creates lazy scopes for [project], using its resolved local part targets.
  LibraryScopeIndex(HeimdallProject project) : _project = project;

  final HeimdallProject _project;

  final _scopes = <HeimdallSourceFile, LibraryScope>{};

  // Reverse the importer's resolved part targets once, rather than searching
  // every project file for each declaration evaluated in a part.
  late final Map<HeimdallSourceFile, Set<HeimdallSourceFile>> _owners = _indexOwners();

  Map<HeimdallSourceFile, Set<HeimdallSourceFile>> _indexOwners() {
    final owners = <HeimdallSourceFile, Set<HeimdallSourceFile>>{};
    for (final part in _project.resolvedParts) {
      final dependency = _project.dependencyOf(part);
      for (final target in dependency.targetFiles) {
        (owners[target] ??= {}).add(dependency.file);
      }
    }
    return owners;
  }

  /// Reuses the library files, directives and local names for [file].
  ///
  /// [file] must be an imported source file. A library includes its resolved
  /// parts; a part also sees its owning library and sibling parts. Owners come
  /// from `part` directives, so an unrelated `part of` name cannot attach a file
  /// to another library. Files and dependencies in the result are unmodifiable.
  LibraryScope scopeOf(HeimdallSourceFile file) {
    return _scopes.putIfAbsent(file, () {
      final owners = file.partOfDirectives.isEmpty ? [file] : _owners[file] ?? const <HeimdallSourceFile>{};
      return LibraryScope._(
        List.unmodifiable({
          file,
          for (final owner in owners) ...[
            owner,
            for (final part in owner.resolvedParts(_project)) ..._project.dependencyOf(part).targetFiles,
          ],
        }),
        List.unmodifiable([
          ...file.importDirectives,
          ...file.partDirectives,
          if (file.partOfDirectives.isNotEmpty)
            for (final owner in owners) ...[
              ...owner.importDirectives,
              ...owner.partDirectives,
            ],
        ]),
      );
    });
  }
}
