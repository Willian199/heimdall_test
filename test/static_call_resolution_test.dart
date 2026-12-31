import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

import 'code_fixtures/static_call_resolution/cases.dart' as native;

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/static_call_resolution');
  final fields = native.Fields();

  test('compiler validates callable, generic and lexical binding fixtures', () {
    expect(fields.viaMemberField, 5);
    expect(fields.explicitGeneric, isA<String>());
    expect(fields.inheritedGeneric, isA<String>());
    expect(fields.callable, isA<int>());
    expect(fields.loop, isA<int>());
    expect(fields.normalLoop, isA<int>());
    expect(fields.shadowedLoop, isA<int>());
    expect(fields.typedCatch, isA<StateError>());
    expect(fields.crossScope, isA<String>());
    expect(fields.crossTearOff, isA<String>());
  });

  for (final (name, type, compilerType) in [
    ('viaGetter', 'int', _staticTypeOf(fields.viaGetter)),
    ('viaStaticGetter', 'int', _staticTypeOf(fields.viaStaticGetter)),
    ('viaMemberGetter', 'int', _staticTypeOf(fields.viaMemberGetter)),
    ('viaMemberField', 'int', _staticTypeOf(fields.viaMemberField)),
    ('genericVariable', 'String', _staticTypeOf(fields.genericVariable)),
    ('explicitGeneric', 'String', _staticTypeOf(fields.explicitGeneric)),
    ('inferredGeneric', 'int', _staticTypeOf(fields.inferredGeneric)),
    ('callable', 'int', _staticTypeOf(fields.callable)),
    ('namedCall', 'String', _staticTypeOf(fields.namedCall)),
    ('functionCall', 'int', _staticTypeOf(fields.functionCall)),
    ('inheritedGeneric', 'String', _staticTypeOf(fields.inheritedGeneric)),
    ('loop', 'int', _staticTypeOf(fields.loop)),
    ('normalLoop', 'int', _staticTypeOf(fields.normalLoop)),
    ('shadowedLoop', 'int', _staticTypeOf(fields.shadowedLoop)),
    ('typedCatch', 'StateError', _staticTypeOf(fields.typedCatch)),
    ('mixed', 'List<Object>', _staticTypeOf(fields.mixed)),
    ('commonIterable', 'Object', _staticTypeOf(fields.commonIterable)),
    ('sameGeneric', 'List<Object>', _staticTypeOf(fields.sameGeneric)),
    ('crossScope', 'String', _staticTypeOf(fields.crossScope)),
    ('crossTearOff', 'String', _staticTypeOf(fields.crossTearOff)),
    ('forwardDefaults', 'num?', _staticTypeOf(fields.forwardDefaults)),
    ('defaultTearOff', 'num?', _staticTypeOf(fields.defaultTearOff)),
    ('implicitParameter', 'String', _staticTypeOf(fields.implicitParameter)),
    ('iterableArgument', 'int', _staticTypeOf(fields.iterableArgument)),
    ('mapArgument', 'String', _staticTypeOf(fields.mapArgument)),
    ('collectionLoop', 'List<int>', _staticTypeOf(fields.collectionLoop)),
    ('stackTrace', 'StackTrace', _staticTypeOf(fields.stackTrace)),
  ]) {
    test('$name resolves its static type $type', () {
      expect(compilerType, type, reason: 'The expected type must match Dart static inference.');
      final query = switch (type) {
        'List<Object>' => 'List<Object!>!',
        'List<int>' => 'List<int!>!',
        _ => type.endsWith('?') ? type : '$type!',
      };
      final rule = Heimdall.fields().that().haveName(name).should().haveDeclaredFieldTypeName(query);
      final report = rule.check(project);
      expect(report.checkedCount, 1);
      report.assertNoFindings();
    });
  }
}

// Generic inference captures the expression's static type, including nullable
// types whose runtime value is null and collections with a wider element type.
String _staticTypeOf<T>(T value) => '$T';
