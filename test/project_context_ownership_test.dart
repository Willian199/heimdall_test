import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  const fixture = 'test/importer_fixtures/basic_project';

  test('member metadata belongs to its imported project', () {
    const importer = HeimdallFileImporter(useCache: false);
    final first = importer.importPath(fixture);
    final second = importer.importPath(fixture);
    final node = first.methods.first;
    final member = first.memberOf(node);

    expect(member.node, same(node));
    expect(member.owner, same(first.declarationOf(node.owner)));
    expect(first.memberOf(node), same(member));
    expect(() => second.memberOf(node), throwsStateError);
    expect(member.sourcePath, member.owner.unit.absolutePath);
    expect(member.location, member.owner.unit.lineInfo.getLocation(node.offset));
    expect(member.parameters.clear, throwsUnsupportedError);
    expect(member.executableExpressions.clear, throwsUnsupportedError);
  });

  test('import filters keep dependency resolution isolated between snapshots', () {
    final complete = const HeimdallFileImporter(useCache: false).importPath(fixture);
    final partial = HeimdallFileImporter(
      useCache: false,
      importOptions: [PathPredicateImportOption((path) => path.endsWith('user_repository.dart'))],
    ).importPath(fixture);
    final completeSource = complete.files.singleWhere((file) => file.relativePath.endsWith('user_repository.dart'));
    final partialSource = partial.files.single;
    const targetUri = 'package:sample/src/domain/user.dart';
    final completeNode = completeSource.importDirectives.singleWhere((directive) => directive.targetUri == targetUri);
    final partialNode = partialSource.importDirectives.singleWhere((directive) => directive.targetUri == targetUri);
    final completeDependency = complete.resolveDirective(completeNode);
    final partialDependency = partial.resolveDirective(partialNode);
    final target = complete.fileByRelativePath('lib/src/domain/user.dart')!;

    expect(partialSource.absolutePath, completeSource.absolutePath);
    expect(partialNode, isNot(same(completeNode)));
    expect(completeDependency.file, same(completeSource));
    expect(partialDependency.file, same(partialSource));
    expect(completeDependency.targetFile, same(target));
    expect(partialDependency.targetFile, isNull);
    expect(partialDependency.targetPath, completeDependency.targetPath);
    expect(completeSource.resolvedImports(complete), contains(completeNode));
    expect(partialSource.unresolvedLocalImports(partial), contains(partialNode));
    expect(partialSource.resolvedImports(partial), isEmpty);
    expect(() => complete.resolveDirective(partialNode), throwsStateError);
    expect(() => partial.resolveDirective(completeNode), throwsStateError);
    expect(complete.resolveDirective(completeNode).targetFile, same(target));
    expect(partial.resolveDirective(partialNode).targetFile, isNull);
  });

  test('syntax helpers work on consultation nodes without imported context', () {
    final syntax = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/context_ownership');
    final unit = syntax.files.single.unit;
    final directive = unit.directives.single;
    final declaration = unit.declarations.single;
    final field = declaration.fields.single;
    final project = const HeimdallFileImporter(useCache: false).importPath(fixture);

    expect(directive.targetUris, ['dart:collection', 'dart:convert']);
    expect(directive.line, 1);
    expect(directive.targetUris.clear, throwsUnsupportedError);
    expect(field.owner, same(declaration));
    expect(field.ownerName, 'Example');
    expect(field.line, 4);
    expect(field.isFinal, isTrue);
    expect(() => project.memberOf(field), throwsStateError);
    expect(() => project.resolveDirective(directive), throwsStateError);
  });
}
