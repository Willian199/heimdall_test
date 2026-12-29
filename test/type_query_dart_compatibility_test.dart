import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:test/test.dart';

// These are Dart assignments, not DSL marker queries. Keep the directional
// checks even when a DSL query intentionally accepts either nullability.
void main() {
  for (final (fixture, cases) in <(String, List<(String, String, bool)>)>[
    (
      'static_type_flow',
      [
        ('partialReturn', 'int? Function(bool)', true),
        ('partialReturn', 'int Function(bool)', false),
        ('asyncPartialReturn', 'Future<int?> Function(bool)', true),
        ('asyncPartialReturn', 'Future<int> Function(bool)', false),
        ('localPartialReturn', 'int? Function(bool)', true),
        ('localPartialReturn', 'int Function(bool)', false),
      ],
    ),
    (
      'type_fragment_review',
      [
        ('nullableLabelled', '({int T, String value})?', true),
        ('nullableLabelled', '({int T, String value})', false),
        ('labelled', '({int T, String value})?', true),
        ('callback', 'U Function<U>(U)', true),
        ('callback', 'int Function(int)', false),
      ],
    ),
    (
      'static_type_review',
      [
        ('nullableAwait', 'async.Future<int?>', true),
        ('nullableAwait', 'async.Future<int>', false),
      ],
    ),
    (
      'type_scope_review',
      [
        ('future', 'FutureOr<int>?', true),
        ('future', 'FutureOr<int?>', true),
        ('future', 'FutureOr<NullableNumber>', true),
        ('future', 'FutureOr<int>', false),
        ('value', 'FutureOr<int>?', true),
        ('union', 'FutureOr<num>', true),
      ],
    ),
  ]) {
    group(fixture, () {
      late HeimdallProject project;
      setUpAll(() {
        project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/$fixture');
        expect(project.parseErrors, isEmpty);
      });
      for (final (name, target, compatible) in cases) {
        test('Dart assignment $name -> $target is $compatible', () {
          final member = project.members.singleWhere((member) => member.name == name);
          final actual = project.staticTypes.field(member);
          expect(actual, isNotNull);
          expect(
            TypeAssignability.isAssignableTypeUse(
              actual!,
              TypeUse.parse(text: target, source: member.owner.node),
              project,
              allowDynamicDowncast: false,
            ),
            compatible,
          );
        });
      }
    });
  }

  test('Dart assignments preserve nullable method bounds at every argument position', () {
    final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/type_scope_review');
    for (final (name, accepted, rejected) in [
      ('nullable', 'Cubit?', 'Cubit'),
      ('nested', 'List<Cubit?>', 'List<Cubit>'),
    ]) {
      final member = project.members.singleWhere((member) => member.name == name);
      final parameter = member.parameters.single;
      final actual = project.staticTypes.parameter(parameter, member.owner.node, member: member.node);
      expect(actual, isNotNull);
      expect(TypeAssignability.isAssignableTypeUse(actual!, TypeUse.parse(text: accepted, source: member.owner.node), project), isTrue);
      expect(TypeAssignability.isAssignableTypeUse(actual, TypeUse.parse(text: rejected, source: member.owner.node), project), isFalse);
    }
  });

  test('Dart Object assignments still require an extension type interface', () {
    final project = const HeimdallFileImporter(useCache: false).importPath('test/extension_object_assignability_fixtures/lib');
    for (final (name, compatible) in [('UserName', false), ('ObjectName', true)]) {
      final source = project.declarations.singleWhere((declaration) => declaration.name == name).node;
      expect(
        TypeAssignability.isAssignableTypeUse(TypeUse.parse(text: name, source: source), TypeUse.parse(text: 'Object', source: source), project),
        compatible,
      );
    }
  });
}
