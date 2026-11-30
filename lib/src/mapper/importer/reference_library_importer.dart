import 'dart:async';
import 'dart:collection';
import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;

/// One lazy SDK/package library reader owned by an imported project snapshot.
///
/// Consultation ASTs and indexes remain here, separate from validation files,
/// declarations, namespaces and dependency graphs. A content query reads its
/// permitted import/export graph in one batch, then disposes the analyzer.
/// Only parsed units remain in the snapshot; no live session is retained.
final class ReferenceLibraryImporter {
  /// Creates a query-only importer in the package's analysis context.
  /// [packageRoot] is the absolute directory used for package URI resolution;
  /// [options] controls allowed libraries and the optional SDK directory. Contents
  /// are read only when queried and remain associated with this snapshot.
  ReferenceLibraryImporter(String packageRoot, this.options) : _packageRoot = packageRoot;

  final String _packageRoot;

  late final String _contextPath = _analysisContextPath();

  String _analysisContextPath() {
    final metadata = p.join(_packageRoot, 'pubspec.yaml');
    // A file retains package resolution without scanning nested package roots.
    return File(metadata).existsSync() ? metadata : _packageRoot;
  }

  /// Immutable allowlist used by this snapshot.
  final ReferenceImportOptions options;

  late final _libraries = <String, ReferenceLibrary>{};
  final _units = <String, List<CompilationUnit>>{};

  List<CompilationUnit> _parse(String uri) {
    if (_units[uri] case final cached?) {
      return cached;
    }
    final collection = AnalysisContextCollection(
      includedPaths: [_contextPath],
      sdkPath: resolveDartSdkPath(Platform.resolvedExecutable, sdkPath: options.sdkPath),
    );
    try {
      final session = collection.contextFor(_contextPath).currentSession;
      final pending = ListQueue<String>()..add(uri);
      final batch = <String, List<CompilationUnit>>{};
      while (pending.isNotEmpty) {
        final current = pending.removeFirst();
        if (_units.containsKey(current) || batch.containsKey(current)) {
          continue;
        }
        final path = session.uriConverter.uriToPath(Uri.parse(current));
        final parsed = path == null ? null : session.getParsedLibrary(path);
        final units = batch[current] = parsed is ParsedLibraryResult
            ? List<CompilationUnit>.unmodifiable([for (final unit in parsed.units) unit.unit])
            : const [];
        for (final directive in units.expand((unit) => unit.directives)) {
          if (directive is ImportDirective || directive is ExportDirective) {
            for (final target in (directive as UriBasedDirective).targetUris) {
              final targetUri = Uri.tryParse(target);
              if (targetUri == null) {
                continue;
              }
              final resolved = Uri.parse(current).resolveUri(targetUri).toString();
              if (options.allows(resolved)) {
                pending.add(resolved);
              }
            }
          }
        }
      }
      // Publish only successful batches. A failed read can be retried without
      // exposing an incomplete library graph or retaining its analysis session.
      _units.addAll(batch);
      return _units[uri]!;
    } finally {
      // The public importer is synchronous. Start analyzer shutdown on every
      // exit; its asynchronous completion never becomes project-owned state.
      unawaited(collection.dispose());
    }
  }

  /// Returns a lazy handle to an allowed library, without reading it yet.
  ///
  /// Returns null for denied URIs. Allowed but unavailable libraries have no
  /// units. Those results are cached too; use a fresh project after changes.
  /// [uri] is an exact `dart:` or `package:` library URI. Returning a handle
  /// does not read source files or follow the library's imports and exports.
  ReferenceLibrary? library(String uri) {
    if (!options.allows(uri)) {
      return null;
    }
    return _libraries.putIfAbsent(uri, () => ReferenceLibrary._(uri, this));
  }

  /// Whether an allowed SDK type or its ancestors declares [member].
  ///
  /// Package homonyms cannot mask SDK types. This preserves the native-member
  /// lookup used by extension queries while sharing the library import/cache.
  /// [type] is an unqualified class name and [member] is an instance member's
  /// identifier. Checks written parent types in allowed SDK libraries, including
  /// inherited `Object` members. Unknown types return false.
  bool hasSdkInstanceMember(String type, String member) {
    final visited = <String>{};
    bool visit(String name) {
      if (!visited.add(name)) {
        return false;
      }
      for (final uri in options.sdkLibraries) {
        final declaration = library(uri)?.types[name];
        if (declaration != null) {
          return declaration.instanceMembers.contains(member) ||
              declaration.parents.any((parent) => visit(parent.name.lexeme)) ||
              name != 'Object' && visit('Object');
        }
      }
      return false;
    }

    return visit(type);
  }
}

/// Parsed consultation library, identified by its full URI rather than a name.
final class ReferenceLibrary {
  ReferenceLibrary._(this.uri, this.importer);

  /// Reader retaining the originating package's URI configuration and allowlist.
  @internal
  final ReferenceLibraryImporter importer;

  /// Library identity, including SDK library or package name and library path.
  final String uri;

  /// Parsed library and part units for future type-aware queries.
  /// These nodes have no Heimdall validation context attached.
  late final List<CompilationUnit> units = importer._parse(uri);

  /// Classes indexed once when this library is first consulted.
  late final Map<String, ReferenceType> types = Map.unmodifiable({
    for (final unit in units)
      for (final declaration in unit.declarations.whereType<ClassDeclaration>()) declaration.namePart.typeName.lexeme: ReferenceType._(declaration),
  });
}

/// Preprocessed class metadata shared by consultation queries.
final class ReferenceType {
  ReferenceType._(this.declaration);

  /// Original declaration, preserving generic parameters and annotations.
  final ClassDeclaration declaration;

  /// Instance member names; static members and constructors are excluded.
  late final Set<String> instanceMembers = Set.unmodifiable({
    if (declaration.body case BlockClassBody(:final members))
      for (final member in members) ...[
        if (member is MethodDeclaration && !member.isStatic) member.name.lexeme,
        if (member is FieldDeclaration && !member.isStatic)
          for (final variable in member.fields.variables) variable.name.lexeme,
      ],
  });

  /// Parent syntax, preserving prefixes and generic arguments for future queries.
  late final List<NamedType> parents = List.unmodifiable([
    ...?declaration.withClause?.mixinTypes.reversed,
    if (declaration.extendsClause case final clause?) clause.superclass,
    ...?declaration.implementsClause?.interfaces,
  ]);
}
