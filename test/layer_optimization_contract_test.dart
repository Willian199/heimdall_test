import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/enum/layer_dependency_scope.dart';
import 'package:test/test.dart';

const _extensions = 'test/architecture_fixtures/extension_access';

HeimdallProject _import(String path) => const HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions.none()).importPath(path);

void main() {
  test('candidate filtering keeps stronger competitors but returns only requested extensions', () {
    final project = _import('$_extensions/specific/lib');
    final consumer = project.fileByRelativePath('repositories/consumer.dart')!.members.single;
    final broad = project.fileByRelativePath('extensions/failure_text.dart')!.extensionDeclarations.single;
    final narrow = project.fileByRelativePath('allowed_extensions/narrow.dart')!.extensionDeclarations.single;
    final index = ExtensionReferenceIndex(consumer, project);

    expect(index.referencedExtensions(), {narrow});
    expect(index.referencedExtensions(candidates: {broad}), isEmpty);
    expect(index.referencedExtensions(candidates: {narrow}), {narrow});
    expect(index.referencedExtensions(candidates: {}), isEmpty);
  });

  test('named namespace lookups reject foreign snapshots even for absent names', () {
    const path = 'test/architecture_fixtures/layer_issues/multiple_types/lib';
    final project = _import(path);
    final other = _import(path);
    final foreign = other.fileByRelativePath('domain/model.dart')!;
    final directive = project.fileByRelativePath('ui/profile.dart')!.importDirectives.single;
    final namespace = project.declarationNamespace;

    expect(() => namespace.exportedSymbols(foreign), throwsStateError);
    for (final name in ['User', 'notPresent']) {
      expect(() => namespace.exportedSymbols(foreign, name: name), throwsStateError);
      expect(() => namespace.visibleSymbols(directive, foreign, name: name), throwsStateError);
    }
  });

  test('export traversal agrees with an independent per-name traversal', () {
    const cases = 'test/architecture_fixtures/layer_dependency_paths/barrel_exports/cases';
    for (final path in [
      'test/importer_fixtures/core_review/namespaces',
      'test/architecture_fixtures/layer_issues/review_exported_part/lib',
      'test/architecture_fixtures/layer_issues/value_export_cycle/lib',
      'test/architecture_fixtures/layer_issues/value_export_diamond/lib',
      'test/architecture_fixtures/layer_accessor_visibility/lib',
      for (final fixture in [
        'shared_finite_visibility',
        'shared_open_visibility',
        'shared_mixed_visibility',
        'cycle_diamond',
        'conditional_exports',
        'transitive_accessor_shadow',
      ])
        '$cases/$fixture/lib',
    ]) {
      final project = _import(path);
      final names = {for (final file in project.files) ...file.libraryNames}.where((name) => !name.startsWith('_') && !name.startsWith('<')).toList();
      for (final file in project.files) {
        final expected = {
          for (final name in names)
            for (final setter in [false, true]) ..._exportedName(project, file, name, setter, {}),
        };
        expect(project.declarationNamespace.exportedSymbols(file), unorderedEquals(expected), reason: '$path/${file.relativePath}');
        for (final name in names) {
          expect(
            project.declarationNamespace.exportedSymbols(file, name: name),
            unorderedEquals(expected.where((symbol) => symbol.name == name)),
            reason: '$path/${file.relativePath}:$name',
          );
        }
      }
    }
  });

  test('layer findings agree with exhaustive dependency analysis in every scope', () {
    for (final fixture in [
      'conditional_extensions',
      'conditional_specificity_control',
      'conditional_facade_control',
      'generic_extension',
      'extension_bound_control',
      'imported_variable',
      'prefixed_variable',
      'local_getter',
      'local_setter',
      'local_accessors_control',
    ]) {
      final project = _import('test/architecture_fixtures/architecture_round_two/$fixture/lib');
      final dependencies = {
        for (final declaration in project.declarations)
          declaration: DeclarationDependencyProcessor.allDeclarationDependenciesFrom(declaration, project),
      };
      for (final names in [
        ['A', 'B', 'C'],
        ['A', 'C'],
      ]) {
        final layers = {
          for (final file in project.files) file: names.where((name) => file.relativePath.startsWith('features/${name.toLowerCase()}/')).firstOrNull,
        };
        for (final scope in LayerDependencyScope.values) {
          final builder = Heimdall.layers();
          for (final name in names) {
            builder.layer(name).allowEmpty().definedBy(['features/${name.toLowerCase()}/**']);
          }
          builder.whereLayer('A').mayOnlyAccessLayers(['C']).whereLayer('C').mayOnlyBeAccessedByLayers(['B']);
          switch (scope) {
            case LayerDependencyScope.importedFiles:
              builder.consideringOnlyImportedDependencies();
            case LayerDependencyScope.declaredLayers:
              builder.consideringOnlyDependenciesInLayers();
            case LayerDependencyScope.projectFiles:
              builder.consideringAllDependencies();
          }
          final expected = <(String?, int?, String)>{};
          for (final entry in dependencies.entries) {
            final sourceLayer = layers[entry.key.unit];
            if (sourceLayer == null) {
              continue;
            }
            for (final dependency in entry.value) {
              final targetLayer = layers[dependency.target.unit];
              final forbidden = targetLayer == null
                  ? scope != LayerDependencyScope.declaredLayers
                  : sourceLayer == 'A' && targetLayer != 'C' || targetLayer == 'C' && sourceLayer != 'B';
              if (!forbidden) {
                continue;
              }
              final access = targetLayer == null ? 'accesses undeclared layer' : 'may not access $targetLayer';
              expected.add((
                project.resolveDirective(dependency.directive).originPath,
                dependency.directive.line,
                '${entry.key.name} in layer $sourceLayer $access via ${dependency.targetUri}',
              ));
            }
          }
          final findings = builder.asRule().check(project).findings;
          expect(
            findings.map((finding) => (finding.filePath, finding.line, finding.message)),
            unorderedEquals(expected),
            reason: '$fixture, $scope, $names',
          );
        }
      }
    }
  });
}

// Resolve one read/write name by enumerating simple export paths. This deliberately
// uses no open/complement sets or global visited state from the optimized walker.
Set<DeclarationSymbol> _exportedName(
  HeimdallProject project,
  HeimdallSourceFile file,
  String name,
  bool setter,
  Set<HeimdallSourceFile> path,
) {
  if (path.contains(file)) {
    return {};
  }
  final local = [
    ...project.declarationNamespace.declaredSymbols(file),
    for (final directive in file.partDirectives)
      for (final part in project.resolveDirective(directive).targetFiles) ...project.declarationNamespace.declaredSymbols(part),
  ].where((symbol) => symbol.name == name).toList();
  final own = local.where((symbol) => (symbol.kind == DeclarationSymbolKind.setter) == setter).toSet();
  final variableSetter = local.any((symbol) {
    final node = symbol.declaration.node;
    if (symbol.kind != DeclarationSymbolKind.variable || node is! TopLevelVariableDeclaration || node.variables.isConst) {
      return false;
    }
    final variable = node.variables.variables.singleWhere((variable) => variable.name.lexeme == name);
    return !node.variables.isFinal || node.variables.lateKeyword != null && variable.initializer == null;
  });
  if (own.isNotEmpty || setter && variableSetter) {
    return own;
  }
  return {
    for (final export in file.exportDirectives)
      if (export.combinators.every(
        (combinator) => switch (combinator) {
          ShowCombinator(:final shownNames) => shownNames.any((identifier) => identifier.name == name),
          HideCombinator(:final hiddenNames) => hiddenNames.every((identifier) => identifier.name != name),
        },
      ))
        for (final target in project.resolveDirective(export).targetFiles) ..._exportedName(project, target, name, setter, {...path, file}),
  };
}
