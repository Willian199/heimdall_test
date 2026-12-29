import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/enum/layer_dependency_scope.dart';
import 'package:test/test.dart';

import 'architecture_fixtures/layer_accessor_visibility/main.dart' as native;

void main() {
  const root = 'test/architecture_fixtures/layer_accessor_visibility/lib';
  final project = const HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions.none()).importPath(root);

  test('Dart accepts separate local getter and reexported explicit setter namespaces', () {
    expect(native.Reader().read(), 7);
    native.Writer().write();
    native.Updater().update();
    native.LateWriter().write();
  });

  for (final scope in LayerDependencyScope.values) {
    test('layer checks distinguish reads, writes and updates through a local getter ($scope)', () {
      final builder = Heimdall.layers()
          .layer('Application')
          .definedBy(['app/**'])
          .layer('Api')
          .definedBy(['api/**'])
          .layer('Domain')
          .definedBy(['domain/**'])
          .whereLayer('Application')
          .mayOnlyAccessLayers(['Api']);
      switch (scope) {
        case LayerDependencyScope.importedFiles:
          builder.consideringOnlyImportedDependencies();
        case LayerDependencyScope.declaredLayers:
          builder.consideringOnlyDependenciesInLayers();
        case LayerDependencyScope.projectFiles:
          builder.consideringAllDependencies();
      }
      final report = builder.asRule().check(project);
      expect(
        report.findings.map((finding) => finding.message),
        unorderedEquals([
          'Writer in layer Application may not access Domain via ../api/getter.dart',
          'Updater in layer Application may not access Domain via ../api/getter.dart',
        ]),
      );
    });
  }

  test('setter metadata distinguishes individual variables in a shared late final declaration', () {
    final file = project.fileByRelativePath('api/late_variable.dart')!;
    final symbols = project.declarationNamespace.declaredSymbols(file);
    expect(symbols.singleWhere((symbol) => symbol.name == 'token').declaresSetter, isTrue);
    expect(symbols.singleWhere((symbol) => symbol.name == 'initialized').declaresSetter, isFalse);
  });

  test('late final variables without an initializer hide reexported setters', () {
    final consumer = project.classDeclarations.singleWhere((declaration) => declaration.name == 'LateWriter');
    final dependencies = DeclarationDependencyProcessor.allDeclarationDependenciesFrom(consumer, project);
    expect(dependencies.map((dependency) => dependency.target.relativePath), ['api/late_variable.dart']);
  });
}
