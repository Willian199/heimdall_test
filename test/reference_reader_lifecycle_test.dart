import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

import 'importer_fixtures/reference_readers/compile_checks.dart' as native;

const _root = 'test/importer_fixtures/reference_readers';
const _package = 'review_reference';
const _definitions = 'package:review_reference/definitions.dart';
const _queries = 'package:review_reference/queries.dart';
const _graph = 'package:review_reference/graph_root.dart';
const _shadowNames = ['VariableToken', 'SecondVariableToken', 'FunctionToken', 'GetterToken', 'PartToken'];

HeimdallProject _loadProject({bool useCache = false, String root = 'consumer/lib', ReferenceImportOptions? options}) => HeimdallFileImporter(
  useCache: useCache,
  referenceOptions: options ?? ReferenceImportOptions(packages: [_package]),
).importPath('$_root/$root');

void main() {
  tearDown(HeimdallFileImporter.clearCache);

  test('standalone readers reject denied URIs before reading the package configuration', () {
    final reader = ReferenceSourceReader(
      '$_root/consumer',
      ReferenceImportOptions(sdkLibraries: [], packages: [_package], packageConfigPath: '$_root/missing.json'),
    );

    expect(reader.library('package:other/other.dart'), isNull);
    expect(reader.libraries(['dart:core', 'package:other/other.dart']), isEmpty);
    expect(() => reader.library(_definitions), throwsA(isA<Exception>()));
  });

  test('reader and project permissions both apply to individual and batched reads', () {
    final project = _loadProject(options: ReferenceImportOptions(packageLibraries: [_definitions]));
    final reader = ReferenceSourceReader(
      project.packageRootPath,
      ReferenceImportOptions(sdkLibraries: [], packages: [_package]),
      project: project,
    );
    final allowed = project.referenceLibraries.library(_definitions)!;
    expect(project.referenceLibraries.sourceFiles('dart:core'), isNotEmpty);
    for (final denied in ['dart:core', _queries]) {
      expect(reader.library(denied), isNull);
      expect(reader.sourceFiles(denied), isEmpty);
      expect(reader.readSources(denied), isEmpty);
      expect(reader.unitsFor(denied), isEmpty);
    }
    expect(reader.libraries([_queries, _definitions, 'dart:core']), [same(allowed)]);
    expect(reader.readSources(_definitions).first.unit, same(allowed.units.first));
  });

  group('one project shared across tests without lifecycle calls', () {
    late HeimdallProject project;
    late List<CompilationUnit> originalUnits;
    setUpAll(() {
      project = _loadProject();
      originalUnits = project.referenceLibraries.library(_definitions)!.units;
    });

    test('reads reference data in the first test', () {
      final library = project.referenceLibraries.library(_definitions)!;
      expect(library.units.first, same(originalUnits.first));
      expect(library.units, orderedEquals(originalUnits));
      expect(library.types, contains('PrimaryOnly'));
    });

    test('reads another library after the preceding test clears the cache', () {
      final reader = project.referenceLibraries;
      expect(reader.library(_definitions)!.units.first, same(originalUnits.first));
      expect(reader.library(_definitions)!.units, orderedEquals(originalUnits));
      expect(reader.library('package:review_reference/second.dart')!.types, contains('PrimarySecond'));
      final origin = project.classDeclarations.single.node;
      expect(project.referenceTypes.visible(origin, 'PublicToken', prefix: 'reference').single.library!.uri, _definitions);
      Heimdall.classes().should().haveTypeName('Inspection').check(project).assertNoFindings();
    });
  });

  test('reference libraries reuse canonical ASTs across content queries', () {
    final project = _loadProject();
    final reader = project.referenceLibraries;
    final first = reader.library(_definitions)!;
    final units = first.units;
    expect(reader.library('package:review_reference/second.dart')!.types, contains('PrimarySecond'));
    expect(reader.library(_definitions), same(first));
    expect(reader.library(_definitions), equals(first));
    expect(first.units.first, same(units.first));
    expect(first.units, orderedEquals(units));
    expect(first.types, contains('PrimaryOnly'));
  });

  test('handles remain lazy and a failed read cannot invalidate another snapshot', () {
    final invalid = _loadProject(options: ReferenceImportOptions(sdkPath: '$_root/missing_sdk'));
    final library = invalid.referenceLibraries.library('dart:core')!;
    expect(invalid.classDeclarations.single.name, 'Inspection');
    expect(library.uri, 'dart:core');
    expect(() => library.units, throwsArgumentError);
    final valid = _loadProject();
    expect(valid.referenceLibraries.library(_definitions)!.types, contains('PrimaryOnly'));
  });

  test('clearing the cache preserves readers of projects still held by callers', () {
    final project = _loadProject(useCache: true);
    final reader = project.referenceLibraries;
    expect(reader.library(_definitions)!.types, contains('PrimaryOnly'));
    HeimdallFileImporter.clearCache();
    expect(reader.library('package:review_reference/second.dart')!.types, contains('PrimarySecond'));
    expect(_loadProject(useCache: true), isNot(same(project)));
  });

  test('nested sources share the primary application dependency graph', () {
    final project = _loadProject(root: 'consumer');
    final primary = project.referenceLibraries;
    final nestedFile = project.fileByRelativePath('packages/other/lib/consumer.dart')!;
    final nested = project.referenceLibrariesFor(nestedFile);
    expect(nested.project, same(primary.project));
    expect(nested.library(_definitions), same(primary.library(_definitions)));
    expect(primary.library(_definitions)!.types, contains('PrimaryOnly'));
    expect(nested.library(_definitions)!.types, contains('PrimaryOnly'));
    HeimdallFileImporter.clearCache();
    expect(primary.library('package:review_reference/second.dart')!.types, contains('PrimarySecond'));
    expect(nested.library('package:review_reference/second.dart')!.types, contains('PrimarySecond'));
  });

  test('standalone readers support source trees without a pubspec or manual cleanup', () {
    final project = _loadProject(root: 'bare');
    final reader = ReferenceSourceReader(project.rootPath, const ReferenceImportOptions.defaults());
    expect(reader.library('dart:core')!.types, contains('int'));
    HeimdallFileImporter.clearCache();
    expect(reader.library('dart:async')!.types, contains('Future'));
  });

  test('external values and parts shadow reexported types without hiding other names', () {
    final project = _loadProject();
    final origin = project.classDeclarations.single.node;
    for (final name in _shadowNames) {
      expect(project.referenceTypes.visible(origin, name, prefix: 'reference'), isEmpty, reason: name);
    }
    final own = project.referenceTypes.visible(origin, 'OwnType', prefix: 'reference').single;
    expect(own.library!.uri, 'package:review_reference/export_shadows.dart');
    expect(project.referenceTypes.visible(origin, 'PublicToken', prefix: 'reference').single.library!.uri, _definitions);
    expect(project.referenceTypes.visible(origin, '_PrivateType', prefix: 'reference'), isEmpty);
    expect(project.referenceTypes.isIntrinsicVisible(origin, 'Never', 'dart:core', prefix: 'reference'), isFalse);
  });

  test('external values block unprefixed type lookup while prefixed and private types remain available', () {
    final project = _loadProject();
    final library = project.referenceLibraries.library('package:review_reference/import_shadows.dart')!;
    for (final name in [..._shadowNames, 'DateTime']) {
      expect(project.referenceTypes.inLibrary(library, name), isEmpty, reason: name);
    }
    for (final name in _shadowNames) {
      expect(project.referenceTypes.inLibrary(library, name, prefix: 'source').single.library!.uri, _definitions, reason: name);
    }
    expect(project.referenceTypes.inLibrary(library, 'OwnType').single.library, same(library));
    expect(project.referenceTypes.inLibrary(library, '_PrivateType').single.library, same(library));
  });

  test('setters shadow local imports while retaining the reexported getter namespace', () {
    expect(native.setterExportType(), isNotNull);
    expect(native.setterImportType(), isNotNull);
    final project = _loadProject();
    final origin = project.classDeclarations.single.node;
    expect(project.referenceTypes.visible(origin, 'SetterToken', prefix: 'reference').single.library!.uri, _definitions);
    final library = project.referenceLibraries.library('package:review_reference/import_shadows.dart')!;
    expect(project.referenceTypes.inLibrary(library, 'SetterToken'), isEmpty);
    expect(project.referenceTypes.inLibrary(library, 'SetterToken', prefix: 'source').single.library!.uri, _definitions);
  });

  for (final order in [
    ['first', 'second', 'graph'],
    ['graph', 'second', 'first'],
  ]) {
    test('cyclic export namespaces are complete in query order $order', () {
      final project = _loadProject();
      final queries = project.referenceLibraries.library(_queries)!;
      for (final prefix in order) {
        final first = project.referenceTypes.inLibrary(queries, 'CycleFirst', prefix: prefix);
        final second = project.referenceTypes.inLibrary(queries, 'CycleSecond', prefix: prefix);
        expect(first.single.library!.uri, 'package:review_reference/cycle_a.dart', reason: prefix);
        if (prefix == 'graph') {
          expect(second, isEmpty);
        } else {
          expect(second.single.library!.uri, 'package:review_reference/cycle_b.dart', reason: prefix);
        }
        expect(project.referenceTypes.inLibrary(queries, 'PublicToken', prefix: prefix).single.library!.uri, _definitions);
        expect(first.clear, throwsUnsupportedError);
        expect(project.referenceTypes.inLibrary(queries, 'CycleFirst', prefix: prefix), equals(first));
      }
    });
  }

  test('export traversals deduplicate diamonds and preserve conditional homonyms and local precedence', () {
    final project = _loadProject();
    final queries = project.referenceLibraries.library(_queries)!;
    final public = project.referenceTypes.inLibrary(queries, 'PublicToken', prefix: 'graph');
    expect(public.single.declaration, same(project.referenceLibraries.library(_definitions)!.typeNamed('PublicToken')));
    expect(project.referenceTypes.inLibrary(queries, 'OwnType', prefix: 'graph').single.library!.uri, _graph);
    final variants = project.referenceTypes.inLibrary(queries, 'Variant', prefix: 'graph');
    expect(
      variants.map((reference) => reference.library!.uri),
      unorderedEquals([
        'package:review_reference/branch.dart',
        'package:review_reference/branch_io.dart',
      ]),
    );
    final missing = project.referenceTypes.inLibrary(queries, 'Missing', prefix: 'graph');
    expect(missing, isEmpty);
    expect(project.referenceTypes.inLibrary(queries, 'Missing', prefix: 'graph'), equals(missing));
    expect(variants.clear, throwsUnsupportedError);
  });

  test('batching and export indexes never grant permission to sibling libraries', () {
    final project = _loadProject(
      options: ReferenceImportOptions(sdkLibraries: [], packageLibraries: [_queries, _graph]),
    );
    final queries = project.referenceLibraries.library(_queries)!;
    expect(project.referenceTypes.inLibrary(queries, 'OwnType', prefix: 'graph').single.library!.uri, _graph);
    for (final name in ['PublicToken', 'CycleFirst', 'CycleSecond', 'Variant']) {
      expect(project.referenceTypes.inLibrary(queries, name, prefix: 'graph'), isEmpty, reason: name);
    }
    expect(project.referenceLibraries.library(_definitions), isNull);
  });
}
