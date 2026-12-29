import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  const importer = HeimdallFileImporter(useCache: false);
  const policy = _TestFixturePolicy();

  test('tests and executed helpers use fixtures without filesystem mutations', () {
    for (final root in ['test', 'example']) {
      expect(policy.violations(importer.importPath(root)), isEmpty, reason: 'Filesystem access or synthetic source snapshot in $root');
    }
  });

  test('fixture policy rejects disk writes, constructor references and writable freeze stores', () {
    final project = importer.importPath('test/code_fixtures/test_fixture_policy');
    final violations = policy.violationsIn(project.fileByRelativePath('unsafe.dart')!).toList();
    for (final operation in ['dart:io', 'File', 'Directory', 'openWrite', 'renameSync', 'HeimdallProject', 'parseString', 'freeze']) {
      expect(violations, contains(contains(operation)), reason: operation);
    }
    expect(policy.violationsIn(project.fileByRelativePath('safe.dart')!), isEmpty);
  });

  test('fixture policy follows helpers imported from fixture directories', () {
    final project = importer.importPath('test/code_fixtures/test_fixture_policy/consumer');
    expect(policy.violations(project), contains(contains('native_fixtures/writer.dart: forbidden import or export dart:io')));
  });
}

final class _TestFixturePolicy {
  const _TestFixturePolicy();

  static final _forbiddenImports = RegExp('^(dart:(io|ffi|mirrors)|package:(file|path|analyzer)/)');
  static const Set<String> _sourceParsers = {'parseString', 'parseFile'};
  static const Set<String> _forbiddenCalls = {
    'File',
    'Directory',
    'Link',
    'RandomAccessFile',
    'Process',
    'HeimdallSourceFile',
    'HeimdallProject',
    'JsonFileFreezeStore',
    ..._sourceParsers,
    'readAsString',
    'readAsStringSync',
    'readAsBytes',
    'readAsBytesSync',
    'readAsLines',
    'readAsLinesSync',
    'openWrite',
    'writeAsString',
    'writeAsStringSync',
    'writeAsBytes',
    'writeAsBytesSync',
    'writeFrom',
    'writeFromSync',
    'writeByte',
    'writeByteSync',
    'writeString',
    'writeStringSync',
    'truncate',
    'truncateSync',
    'createTemp',
    'createTempSync',
    'create',
    'createSync',
    'delete',
    'deleteSync',
    'rename',
    'renameSync',
    'copy',
    'copySync',
    'setLastModified',
    'setLastModifiedSync',
    'setLastAccessed',
    'setLastAccessedSync',
  };

  Iterable<String> violations(HeimdallProject project) sync* {
    final consumers = project.files.where((file) => !file.relativePath.split('/').any((segment) => segment.endsWith('_fixtures'))).toList();
    final visited = consumers.toSet();
    // Fixture code imported as Dart is executed too. Follow local imports,
    // exports and parts instead of excluding those helpers from the audit.
    for (var index = 0; index < consumers.length; index++) {
      final file = consumers[index];
      for (final directive in file.directives.whereType<UriBasedDirective>()) {
        for (final target in project.resolveDirective(directive).targetFiles) {
          if (visited.add(target)) {
            consumers.add(target);
          }
        }
      }
      yield* violationsIn(file);
    }
  }

  Iterable<String> violationsIn(HeimdallSourceFile file) sync* {
    for (final directive in file.directives.whereType<UriBasedDirective>()) {
      for (final uri in directive.targetUris.where(_forbiddenImports.hasMatch)) {
        yield '${file.relativePath}: forbidden import or export $uri';
      }
    }
    for (final node in [...file.directives, ...file.declarations].expand(_nodes)) {
      final name = switch (node) {
        MethodInvocation(:final methodName) => methodName.name,
        InstanceCreationExpression(:final constructorName) => constructorName.type.name.lexeme,
        ConstructorName(:final type) => type.name.lexeme,
        PropertyAccess(target: SimpleIdentifier(:final name)) when _forbiddenCalls.contains(name) => name,
        PropertyAccess(target: PrefixedIdentifier(:final identifier)) when _forbiddenCalls.contains(identifier.name) => identifier.name,
        PrefixedIdentifier(:final prefix) when _forbiddenCalls.contains(prefix.name) => prefix.name,
        SimpleIdentifier(:final name) when _sourceParsers.contains(name) => name,
        _ => null,
      };
      if (_forbiddenCalls.contains(name)) {
        yield '${file.relativePath}:${node.offset}: forbidden operation $name';
      }
      if (name == 'freeze' || node is InstanceCreationExpression && name == 'FreezingHeimdallRule') {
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
            !storePath.value.contains(r'\') &&
            !storePath.value.split('/').any((segment) => segment.isEmpty || segment == '.' || segment == '..') &&
            named['updateMode']?.toSource() == 'FreezeUpdateMode.readOnly' &&
            named['createIfMissing'] is BooleanLiteral &&
            !(named['createIfMissing']! as BooleanLiteral).value;
        final hasStore = named.containsKey('store') && named['store'] is! NullLiteral;
        if (!hasStore && named.isNotEmpty && !invalidEmptyPath && !committedReadOnly) {
          yield '${file.relativePath}:${node.offset}: freeze requires memory storage or a read-only committed baseline fixture';
        }
      }
    }
  }

  Iterable<AstNode> _nodes(AstNode root) sync* {
    yield root;
    for (final child in root.childEntities.whereType<AstNode>()) {
      yield* _nodes(child);
    }
  }
}
