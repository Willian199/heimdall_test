import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

abstract final class _RegexPatterns {
  static final directFixtureAccess = RegExp('^(dart:io|package:(file|path|analyzer)/)');
}

void main() {
  test('tests use imported fixtures and never create files or snapshots', () {
    final project = const HeimdallFileImporter(useCache: false).importPath('test');
    Heimdall.files()
        .that()
        .resideOutsideOfPath('**/*_fixtures/**')
        .should()
        .notImportUriMatching(_RegexPatterns.directFixtureAccess)
        .check(project)
        .assertNoFindings();

    const forbiddenCalls = {
      'File',
      'Directory',
      'Link',
      'Process',
      'HeimdallSourceFile',
      'HeimdallProject',
      'JsonFileFreezeStore',
      'parseString',
      'parseFile',
      'readAsString',
      'readAsStringSync',
      'readAsBytes',
      'readAsBytesSync',
      'readAsLines',
      'readAsLinesSync',
      'writeAsString',
      'writeAsStringSync',
      'writeAsBytes',
      'writeAsBytesSync',
      'createTemp',
      'createTempSync',
      'create',
      'createSync',
      'delete',
      'deleteSync',
      'setLastModified',
      'setLastModifiedSync',
    };
    for (final file in project.files) {
      if (file.relativePath.split('/').any((segment) => segment.endsWith('_fixtures'))) {
        continue;
      }
      for (final node in [...file.directives, ...file.declarations].expand(_nodes)) {
        final name = switch (node) {
          MethodInvocation(:final methodName) => methodName.name,
          InstanceCreationExpression(:final constructorName) => constructorName.type.name.lexeme,
          _ => null,
        };
        expect(forbiddenCalls.contains(name), isFalse, reason: '$name in a test fixture consumer');
        if (name == 'freeze' || name == 'FreezingHeimdallRule') {
          final arguments = switch (node) {
            MethodInvocation(:final argumentList) || InstanceCreationExpression(:final argumentList) => argumentList.arguments,
            _ => const <Argument>[],
          };
          final named = {for (final argument in arguments.whereType<NamedArgument>()) argument.name.lexeme: argument.argumentExpression};
          final storePath = named['storePath'];
          final invalidEmptyPath = storePath is SimpleStringLiteral && storePath.value.isEmpty;
          final committedReadOnly =
              storePath is SimpleStringLiteral &&
              storePath.value.startsWith('test/importer_fixtures/') &&
              !storePath.value.contains('/../') &&
              named['updateMode']?.toSource() == 'FreezeUpdateMode.readOnly' &&
              named['createIfMissing'] is BooleanLiteral &&
              !(named['createIfMissing']! as BooleanLiteral).value;
          expect(
            named.containsKey('store') || named.isEmpty || invalidEmptyPath || committedReadOnly,
            isTrue,
            reason: 'Use memory storage or a committed read-only baseline fixture',
          );
        }
      }
    }
  });
}

Iterable<AstNode> _nodes(AstNode root) sync* {
  yield root;
  for (final child in root.childEntities.whereType<AstNode>()) {
    yield* _nodes(child);
  }
}
