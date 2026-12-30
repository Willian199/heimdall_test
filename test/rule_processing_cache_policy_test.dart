import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath();
  const allowedModels = {
    'HeimdallSourceFile',
    'HeimdallSourceUri',
    'HeimdallProject',
    'HeimdallPackage',
    'HeimdallFile',
    'HeimdallMember',
    'HeimdallDeclaration',
    'HeimdallImportCache',
    'FindingPaths',
    'ReferenceRoot',
  };

  test('lazy computed instance fields belong only to importer models', () {
    final violations = <String>[];
    for (final declaration in project.classDeclarations) {
      if (allowedModels.contains(declaration.name)) {
        continue;
      }
      for (final field in declaration.fields.where((field) => !field.isStatic && field.fields.lateKeyword != null)) {
        for (final variable in field.fields.variables) {
          if (declaration.name == 'ReferenceSourceRegistry' &&
              field.fields.isFinal &&
              const {'_localSourcesByPath', '_localSourcesBySyntax'}.contains(variable.name.lexeme)) {
            continue;
          }
          violations.add('${declaration.name}.${variable.name.lexeme} in ${declaration.relativePath}');
        }
      }
    }
    expect(violations, isEmpty);
  });

  test('source metadata remains reusable while processing queries return fresh results', () {
    final declaration = project.classDeclarations.singleWhere((item) => item.name == 'HeimdallFileImporter');
    final file = declaration.unit;
    expect(file.expressions, same(file.expressions));
    expect(file.syntaxLocations, same(file.syntaxLocations));
    expect(file.expressionsInDeclaration(declaration.node), same(file.expressionsInDeclaration(declaration.node)));

    final first = declaration.node.declaredParentTypes;
    final second = declaration.node.declaredParentTypes;
    expect(second, orderedEquals(first));
    expect(second, isNot(same(first)));
    expect(project.staticTypes, isNot(same(project.staticTypes)));
    expect(project.referenceLibraries.project, same(project));
    expect(project.declarationNamespace.declaredSymbols(file), isNot(same(project.declarationNamespace.declaredSymbols(file))));
  });

  test('reference inputs and handles belong to a single project snapshot', () {
    final library = project.referenceLibraries.library('dart:core')!;
    expect(project.referenceLibraries.library('dart:core'), same(library));
    final units = library.units;
    final reread = library.units;
    expect(reread, isNot(same(units)));
    expect(reread.first, same(units.first));
    expect(library.types, isNot(same(library.types)));
    final standalone = ReferenceSourceReader(project.packageRootPath, project.referenceOptions);
    expect(standalone.library('dart:core'), same(standalone.library('dart:core')));
    expect(standalone.unitsFor('package:not_permitted/library.dart'), isEmpty);
  });
}
