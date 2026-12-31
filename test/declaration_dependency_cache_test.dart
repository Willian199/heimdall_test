import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

const _fixtureRoot = 'test/architecture_fixtures/layer_issues';

HeimdallProject _import(String fixture) => const HeimdallFileImporter(useCache: false).importPath('$_fixtureRoot/$fixture/lib');

HeimdallLayers _layers() => Heimdall.layers().layer('UI').definedBy(['ui/**']).layer('Domain').definedBy(['domain/**']);

void main() {
  tearDown(HeimdallFileImporter.clearCache);

  test('local type lookups return fresh immutable results', () {
    final project = _import('multiple_types');
    final item = project.typeDeclarations.first;
    final references = project.referenceTypes.visible(item.node, item.name);

    expect(references.map((reference) => reference.declaration), contains(item.node));
    expect(references.clear, throwsUnsupportedError);
    expect(project.referenceTypes.visible(item.node, item.name), equals(references));
    expect(project.referenceTypes.visible(item.node, item.name), isNot(same(references)));
    expect(project.referenceTypes.visible(item.node, item.name).map((reference) => reference.declaration), contains(item.node));
  });

  test('declaration expression slices reuse the file index and isolate siblings', () {
    final project = _import('independent_sources');
    final file = project.fileByRelativePath('ui/profile.dart')!;
    final profile = file.declarations.first;
    final header = file.declarations.last;
    // Request a slice before the flattened list: both access orders must work.
    final expressions = file.expressionsInDeclaration(profile);
    expect(expressions, isNotEmpty);
    expect(file.expressionsInDeclaration(profile), same(expressions));
    expect(file.expressionsInDeclaration(header), isNotEmpty);
    expect(expressions.every((expression) => expression.offset >= profile.offset && expression.end <= profile.end), isTrue);
    expect(file.expressionsInDeclaration(header).any(expressions.contains), isFalse);
    expect(file.declarations.expand(file.expressionsInDeclaration), orderedEquals(file.expressions));
    expect(expressions.clear, throwsUnsupportedError);
    expect(file.expressions.clear, throwsUnsupportedError);
  });

  test('the warmed expression index retains nested function calls and annotations', () {
    final nested = _import('review_nested_function').fileByRelativePath('ui/profile.dart')!;
    final flat = nested.expressions;
    final expressions = nested.expressionsInDeclaration(nested.declarations.single);
    expect(expressions.map((expression) => expression.toSource()), contains('answer()'));
    expect(flat, orderedEquals(expressions));
    expect(nested.expressions, same(flat));

    final annotated = _import('function_annotation').fileByRelativePath('ui/profile.dart')!;
    final function = annotated.topLevelFunctions.single;
    expect(annotated.expressionsInDeclaration(function).whereType<SimpleIdentifier>().map((identifier) => identifier.name), contains('User'));
    expect(annotated.expressionsInDeclaration(function), orderedEquals(annotated.expressions));
  });

  test('a file expression slice cannot expose another file declaration', () {
    final project = _import('multiple_types');
    final ui = project.fileByRelativePath('ui/profile.dart')!;
    final domain = project.fileByRelativePath('domain/model.dart')!;
    expect(ui.expressionsInDeclaration(domain.declarations.first), isEmpty);
    expect(ui.expressionsInDeclaration(ui.declarations.single), isNotEmpty);
  });

  test('type and value dependency results are immutable and computed separately', () {
    final project = _import('function_target');
    final profile = project.fileByRelativePath('ui/profile.dart')!.declarations.single;
    final types = DeclarationDependencyProcessor.declarationDependenciesFrom(project.declarationOf(profile), project);
    final all = DeclarationDependencyProcessor.allDeclarationDependenciesFrom(project.declarationOf(profile), project);
    expect(types, isEmpty);
    expect(all, hasLength(1));
    expect(all.single.target.name, 'answer');
    expect(DeclarationDependencyProcessor.declarationDependenciesFrom(project.declarationOf(profile), project), orderedEquals(types));
    expect(DeclarationDependencyProcessor.allDeclarationDependenciesFrom(project.declarationOf(profile), project), orderedEquals(all));
    expect(DeclarationDependencyProcessor.allDeclarationDependenciesFrom(project.declarationOf(profile), project), isNot(same(all)));
    expect(types.clear, throwsUnsupportedError);
    expect(all.clear, throwsUnsupportedError);
  });

  test('declarations in one file compute equivalent immutable library scopes', () {
    final project = _import('independent_sources');
    final file = project.fileByRelativePath('ui/profile.dart')!;
    final first = project.declarationOf(file.declarations.first).unit;
    final second = project.declarationOf(file.declarations.last).unit;
    expect(first, same(second));
    expect(first.libraryUnits, orderedEquals(second.libraryUnits));
    expect(first.libraryTypeNames, unorderedEquals(['Profile', 'Header']));
    expect(first.libraryNames, equals(second.libraryNames));
    expect(first.libraryUnits.clear, throwsUnsupportedError);
    expect(first.libraryDependencies.clear, throwsUnsupportedError);
    expect(first.libraryTypeNames.clear, throwsUnsupportedError);
    expect(first.libraryValueNames.clear, throwsUnsupportedError);
    expect(first.libraryNames.clear, throwsUnsupportedError);
  });

  test('part ownership keeps independent libraries separate without retaining scopes', () {
    final project = _import('two_owners');
    final header = project.fileByRelativePath('ui/header.dart')!.declarations.single;
    final footer = project.fileByRelativePath('ui/footer.dart')!.declarations.single;
    final headerScope = project.declarationOf(header).unit;
    final footerScope = project.declarationOf(footer).unit;
    expect(headerScope.libraryUnits.map((file) => file.relativePath), unorderedEquals(['ui/header.dart', 'ui/profile.dart']));
    expect(footerScope.libraryUnits.map((file) => file.relativePath), unorderedEquals(['ui/footer.dart', 'ui/other.dart']));
    expect(project.declarationOf(header).unit.libraryUnits, orderedEquals(headerScope.libraryUnits));
    expect(
      project.resolveDirective(headerScope.libraryDependencies.whereType<ImportDirective>().single).originPath,
      project.fileByRelativePath('ui/profile.dart')!.absolutePath,
    );
    expect(
      project.resolveDirective(footerScope.libraryDependencies.whereType<ImportDirective>().single).originPath,
      project.fileByRelativePath('ui/other.dart')!.absolutePath,
    );
  });

  test('namespace queries preserve individual visibility and resolved branches', () {
    final project = _import('target_variable_show');
    final file = project.fileByRelativePath('ui/profile.dart')!;
    final directive = file.importDirectives.single;
    final target = project.resolveDirective(directive).targetFiles.single;
    final index = project.declarationNamespace;
    final visible = index.visibleSymbols(directive, target);
    expect(visible.map((symbol) => symbol.name), ['answer']);
    expect(index.exportedSymbols(target).map((symbol) => symbol.name), unorderedEquals(['other', 'answer']));
    expect(index.visibleSymbols(directive, target), equals(visible));
    expect(index.visibleSymbols(directive, target), isNot(same(visible)));
    final declared = index.declaredSymbols(target);
    final repeated = index.declaredSymbols(target);
    expect(repeated, isNot(same(declared)));
    expect(
      repeated.map((symbol) => (symbol.name, symbol.kind, symbol.declaration.node)),
      orderedEquals(declared.map((symbol) => (symbol.name, symbol.kind, symbol.declaration.node))),
    );
    expect(declared.clear, throwsUnsupportedError);
    expect(visible.clear, throwsUnsupportedError);

    final conditional = _import('conditional_types');
    final import = conditional.fileByRelativePath('ui/profile.dart')!.importDirectives.single;
    final primary = conditional.declarationNamespace.visibleSymbols(import, conditional.resolveDirective(import).resolvedTargets.first.file);
    final alternative = conditional.declarationNamespace.visibleSymbols(import, conditional.resolveDirective(import).resolvedTargets.last.file);
    expect(primary.every((symbol) => conditional.declarationOf(symbol.declaration.node).unit.relativePath == 'domain/model.dart'), isTrue);
    expect(alternative.every((symbol) => conditional.declarationOf(symbol.declaration.node).unit.relativePath == 'domain/web.dart'), isTrue);
    expect(primary, isNot(same(alternative)));
  });

  test('named namespace queries match full queries through cycles, parts and filters', () {
    for (final fixture in [
      'value_export_cycle',
      'value_export_diamond',
      'barrel_types',
      'target_variable_show',
      'review_exported_part',
      'conditional_types',
    ]) {
      final project = _import(fixture);
      final namespace = project.declarationNamespace;
      for (final file in project.files) {
        final exported = namespace.exportedSymbols(file);
        for (final name in {'missingName', ...exported.map((symbol) => symbol.name)}) {
          expect(namespace.exportedSymbols(file, name: name), unorderedEquals(exported.where((symbol) => symbol.name == name)));
        }
        for (final directive in file.libraryDependencies) {
          for (final branch in project.resolveDirective(directive).resolvedTargets) {
            final visible = namespace.visibleSymbols(directive, branch.file);
            for (final name in {'missingName', ...visible.map((symbol) => symbol.name)}) {
              expect(namespace.visibleSymbols(directive, branch.file, name: name), unorderedEquals(visible.where((symbol) => symbol.name == name)));
            }
          }
        }
      }
    }
  });

  test('filtered usage queries preserve dependencies and competing allowed extensions', () {
    for (final fixture in ['method', 'specific', 'local', 'hidden']) {
      final project = const HeimdallFileImporter(useCache: false).importPath('test/architecture_fixtures/extension_access/$fixture/lib');
      final consumer = project.fileByRelativePath('repositories/consumer.dart')!.members.singleWhere((declaration) => declaration.name == 'Consumer');
      bool isForbidden(HeimdallDeclaration target) => target.relativePath.startsWith('extensions/');
      final all = DeclarationDependencyProcessor.allDeclarationDependenciesFrom(consumer, project);
      final filtered = DeclarationDependencyProcessor.allDeclarationDependenciesFrom(consumer, project, whereTarget: isForbidden);
      expect(filtered, orderedEquals(all.where((dependency) => isForbidden(dependency.target))), reason: fixture);
      expect(filtered, hasLength(fixture == 'method' ? 1 : 0), reason: fixture);
    }
  });

  test('exported and visible type projections are fresh and immutable', () {
    final project = _import('barrel_types');
    final directive = project.fileByRelativePath('ui/profile.dart')!.importDirectives.single;
    final target = project.resolveDirective(directive).targetFiles.single;
    final exported = project.exportedTypeDeclarationsOf(target);
    final branch = project.visibleTypeDeclarationsThroughTarget(directive, target);
    final visible = project.visibleTypeDeclarationsThrough(directive);
    expect(exported.map((declaration) => declaration.name), unorderedEquals(['User', 'Address']));
    expect(project.exportedTypeDeclarationsOf(target), orderedEquals(exported));
    expect(project.visibleTypeDeclarationsThroughTarget(directive, target), orderedEquals(branch));
    expect(project.visibleTypeDeclarationsThrough(directive), orderedEquals(visible));
    expect(exported.clear, throwsUnsupportedError);
    expect(branch.clear, throwsUnsupportedError);
    expect(visible.clear, throwsUnsupportedError);
  });

  test('only imported source snapshots are reused by the project cache', () {
    HeimdallFileImporter.clearCache();
    const importer = HeimdallFileImporter();
    const root = '$_fixtureRoot/mixed_crossings/lib';
    final first = importer.importPath(root);
    final originalItem = first.fileByRelativePath('ui/profile.dart')!.declarations.first;
    final edges = DeclarationDependencyProcessor.allDeclarationDependenciesFrom(first.declarationOf(originalItem), first);
    final reused = importer.importPath(root);
    expect(reused, same(first));
    expect(DeclarationDependencyProcessor.allDeclarationDependenciesFrom(first.declarationOf(originalItem), reused), orderedEquals(edges));
    expect(DeclarationDependencyProcessor.allDeclarationDependenciesFrom(first.declarationOf(originalItem), reused), isNot(same(edges)));

    HeimdallFileImporter.clearCache();
    final fresh = importer.importPath(root);
    final uncached = const HeimdallFileImporter(useCache: false).importPath(root);
    for (final snapshot in [fresh, uncached]) {
      final item = snapshot.fileByRelativePath('ui/profile.dart')!.declarations.first;
      final newEdges = DeclarationDependencyProcessor.allDeclarationDependenciesFrom(snapshot.declarationOf(item), snapshot);
      expect(snapshot, isNot(same(first)));
      expect(snapshot.declarationNamespace, isNot(same(first.declarationNamespace)));
      expect(snapshot.files.first.libraryUnits, isNot(same(first.files.first.libraryUnits)));
      expect(newEdges, isNot(same(edges)));
      expect(newEdges.single.target, isNot(same(edges.single.target)));
      expect(newEdges.single.target.name, edges.single.target.name);
    }
    expect(DeclarationDependencyProcessor.allDeclarationDependenciesFrom(first.declarationOf(originalItem), first), orderedEquals(edges));
  });

  test('warm dependency caches do not retain the constraints of a previous rule', () {
    final project = _import('mixed_crossings');
    final forbidden = _layers().whereLayer('UI').mayNotAccessAnyLayer().asRule();
    final allowed = _layers().whereLayer('UI').mayOnlyAccessLayers(['Domain']).asRule();
    expect(forbidden.check(project).findings, hasLength(3));
    expect(allowed.check(project).findings, isEmpty);
    expect(forbidden.check(project).findings, hasLength(3));
  });
}
