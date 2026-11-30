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
/// declarations, namespaces and dependency graphs. The first content query
/// prepares every configured library in one collection, then disposes it.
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
  Map<String, List<CompilationUnit>>? _units;

  List<CompilationUnit> _parse(String uri) {
    final units = _units ??= _prepare(uri);
    return units[uri] ?? const [];
  }

  Map<String, List<CompilationUnit>> _prepare(String requestedUri) {
    final total = Stopwatch()..start();
    final contextTime = Stopwatch()..start();
    final discoveryTime = Stopwatch();
    final batch = <String, List<CompilationUnit>>{};
    AnalysisContextCollection? collection;
    var readingMicroseconds = 0;
    var completed = false;
    try {
      collection = AnalysisContextCollection(
        includedPaths: [_contextPath],
        sdkPath: resolveDartSdkPath(Platform.resolvedExecutable, sdkPath: options.sdkPath),
      );
      contextTime.stop();
      discoveryTime.start();
      final session = collection.contextFor(_contextPath).currentSession;
      final pending = ListQueue<String>()
        ..add(requestedUri)
        ..addAll(options.sdkLibraries)
        ..addAll(options.packageLibraries);
      for (final package in options.packages) {
        final path = session.uriConverter.uriToPath(Uri.parse('package:$package/'));
        if (path == null || !Directory(path).existsSync()) {
          continue;
        }
        final libraries = [
          for (final file in Directory(path).listSync(recursive: true, followLinks: false).whereType<File>())
            if (file.path.endsWith('.dart'))
              Uri(
                scheme: 'package',
                pathSegments: [
                  package,
                  ...p.split(p.relative(file.path, from: path)),
                ],
              ).toString(),
        ]..sort();
        pending.addAll(libraries);
      }
      discoveryTime.stop();
      while (pending.isNotEmpty) {
        final current = pending.removeFirst();
        if (batch.containsKey(current)) {
          continue;
        }
        final reading = Stopwatch()..start();
        var status = 'failed';
        var unitCount = 0;
        try {
          final path = session.uriConverter.uriToPath(Uri.parse(current));
          final parsed = path == null ? null : session.getParsedLibrary(path);
          final units = batch[current] = parsed is ParsedLibraryResult
              ? List<CompilationUnit>.unmodifiable([for (final unit in parsed.units) unit.unit])
              : const [];
          unitCount = units.length;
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
          status = switch (parsed) {
            ParsedLibraryResult() => 'loaded',
            NotLibraryButPartResult() => 'part',
            _ => 'unavailable',
          };
        } finally {
          reading.stop();
          readingMicroseconds += reading.elapsedMicroseconds;
          Zone.current.print(
            '[Heimdall][reference-library] uri=$current status=$status units=$unitCount '
            'read=${_milliseconds(reading.elapsedMicroseconds)}ms '
            'preparationElapsed=${_milliseconds(total.elapsedMicroseconds)}ms root=$_packageRoot',
          );
        }
      }
      // Publish one complete snapshot. Later queries, including disconnected
      // libraries and missing URIs, never need another analysis collection.
      final result = Map<String, List<CompilationUnit>>.unmodifiable(batch);
      completed = true;
      return result;
    } finally {
      contextTime.stop();
      discoveryTime.stop();
      final readyMicroseconds = total.elapsedMicroseconds;
      final shutdown = Stopwatch()..start();
      void report() {
        shutdown.stop();
        total.stop();
        Zone.current.print(
          '[Heimdall][reference-import] root=$_packageRoot status=${completed ? 'completed' : 'failed'} '
          'libraries=${batch.values.where((units) => units.isNotEmpty).length} '
          'context=${_milliseconds(contextTime.elapsedMicroseconds)}ms '
          'discovery=${_milliseconds(discoveryTime.elapsedMicroseconds)}ms '
          'read=${_milliseconds(readingMicroseconds)}ms '
          'ready=${_milliseconds(readyMicroseconds)}ms '
          'shutdown=${_milliseconds(shutdown.elapsedMicroseconds)}ms '
          'total=${_milliseconds(total.elapsedMicroseconds)}ms',
        );
      }

      if (collection == null) {
        report();
      } else {
        // The synchronous API starts cleanup automatically. The summary is
        // emitted after shutdown finishes, including its time in the total.
        unawaited(collection.dispose().whenComplete(report));
      }
    }
  }

  static String _milliseconds(int microseconds) => (microseconds / Duration.microsecondsPerMillisecond).toStringAsFixed(3);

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
