import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:test/test.dart';

import 'code_fixtures/static_type_flow/cases.dart' as native;

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/static_type_flow');
  MemberPredicateBuilder field(String name) => Heimdall.fields().that().haveName(name);

  test('common types preserve empty and single-value queries', () {
    final source = project.classDeclarations.first.node;
    final hierarchy = StaticTypeHierarchy(project);
    final type = TypeUse.parse(text: 'int', source: source);

    expect(hierarchy.commonTypeOf(const [], source)?.name, 'dynamic');
    expect(hierarchy.commonTypeOf([type], source), same(type));
  });

  test('an unknown common type stops the input traversal immediately', () {
    final source = project.classDeclarations.first.node;
    final hierarchy = StaticTypeHierarchy(project);

    Iterable<TypeUse?> types() sync* {
      yield null;

      throw StateError('An unknown input must end the query.');
    }

    expect(hierarchy.commonTypeOf(types(), source), isNull);
  });

  test('the compiler confirms nullable returns and generator element types', () async {
    Heimdall.code().shouldParse().check(project).assertNoFindings();
    final fields = native.Fields();
    expect(fields.nullableIndex, isNull);
    expect(fields.partialReturn(false), isNull);
    expect(fields.partialReturn, isNot(isA<int Function(bool)>()));
    expect(await fields.asyncPartialReturn(false), isNull);
    expect(fields.localPartialReturn, isNot(isA<int Function(bool)>()));
    expect(fields.completeReturn, isA<int Function(bool)>());
    expect(fields.throwingBranch, isA<int Function(bool)>());
    for (final generator in [fields.spreadGenerator, fields.mixedGenerator, fields.inheritedGenerator]) {
      expect(generator, isA<Iterable<int> Function()>());
      expect(generator(), everyElement(isA<int>()));
    }
    for (final generator in [fields.asyncSpreadGenerator, fields.asyncMixedGenerator]) {
      expect(generator, isA<Stream<int> Function()>());
      expect(await generator().toList(), everyElement(isA<int>()));
    }
    expect(fields.futureGenerator, isA<Stream<Future<int>> Function()>());
  });

  test('null-aware indexing preserves nullable types on both DSL sides', () {
    for (final name in ['nullableIndex', 'nullableElement']) {
      field(name).should().beNullable().check(project).assertNoFindings();
      field(name).should().haveDeclaredFieldTypeName('int?', strictNullability: true).check(project).assertNoFindings();
      expect(field(name).should().notBeNullable().check(project).findings, hasLength(1));
      field(name).and().areNullable().should().haveName(name).check(project).assertNoFindings();
    }
    field('ordinaryIndex').should().notBeNullable().check(project).assertNoFindings();
  });

  for (final (name, expected, rejected) in [
    ('partialReturn', 'int? Function(bool)', 'int! Function(bool)'),
    ('asyncPartialReturn', 'Future<int?> Function(bool)', 'Future<int!> Function(bool)'),
    ('localPartialReturn', 'int? Function(bool)', 'int! Function(bool)'),
    ('completeReturn', 'int Function(bool)', 'String Function(bool)'),
    ('throwingBranch', 'int Function(bool)', 'String Function(bool)'),
    ('spreadGenerator', 'Iterable<int> Function()', 'Iterable<List<int>> Function()'),
    ('mixedGenerator', 'Iterable<int> Function()', 'Iterable<List<int>> Function()'),
    ('inheritedGenerator', 'Iterable<int> Function()', 'Iterable<List<int>> Function()'),
    ('asyncSpreadGenerator', 'Stream<int> Function()', 'Stream<Stream<int>> Function()'),
    ('asyncMixedGenerator', 'Stream<int> Function()', 'Stream<Stream<int>> Function()'),
    ('futureGenerator', 'Stream<Future<int>> Function()', 'Stream<int> Function()'),
  ]) {
    test('$name agrees with the compiler on its function type', () {
      field(name).should().haveDeclaredFieldTypeAssignableTo(expected, allowDynamicDowncast: false).check(project).assertNoFindings();
      field(name).should().notHaveDeclaredFieldTypeAssignableTo(rejected, allowDynamicDowncast: false).check(project).assertNoFindings();
      field(
        name,
      ).and().haveDeclaredFieldTypeAssignableTo(expected, allowDynamicDowncast: false).should().haveName(name).check(project).assertNoFindings();
    });
  }
}
