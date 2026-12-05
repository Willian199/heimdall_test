import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

import 'code_fixtures/dynamic_signatures/conditional_inheritance/api.dart' as native;

Type _staticTypeOf<T>(T value) => T;

void _expectType<T>(Type actual) => expect(actual, T);

void main() {
  late HeimdallProject project;
  setUpAll(() {
    project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/dynamic_signatures/conditional_inheritance');
  });

  List<String> messages(String path) =>
      Heimdall.code().publicSignaturesShouldNotUseDynamic(pathPattern: path).check(project).findings.map((finding) => finding.message).toList();

  test('the compiler preserves inherited typed methods and dynamic super parameters', () {
    expect(_staticTypeOf(native.Child(1).typed(2)), int);
    expect(_staticTypeOf(native.Child(1).echo(2)), int);
    expect(_staticTypeOf(native.AliasedChild(1).echo(2)), int);
    _expectType<native.Child Function(dynamic)>(_staticTypeOf(native.Child.new));
    _expectType<native.NamedChild Function({required dynamic input})>(_staticTypeOf(native.NamedChild.new));
    _expectType<native.AliasedChild Function(dynamic)>(_staticTypeOf(native.AliasedChild.new));
  });

  test('conditional alternatives preserve typed overrides and generic alias bindings', () {
    expect(messages('api.dart').where((message) => message.startsWith('typed ') || message.startsWith('echo ')), isEmpty);
  });

  test('conditional alternatives expose dynamic positional and named super parameters', () {
    expect(
      messages('api.dart'),
      unorderedEquals([
        'Child has public dynamic parameter input',
        'NamedChild has public dynamic parameter input',
        'AliasedChild has public dynamic parameter input',
      ]),
    );
  });

  test('a dynamic alternative is reported regardless of conditional URI order', () {
    for (final (path, name) in [('mixed.dart', 'MixedChild'), ('mixed_reverse.dart', 'ReversedMixedChild')]) {
      expect(
        messages(path),
        unorderedEquals([
          '$name has public dynamic parameter input',
          'echo has public dynamic return type',
          'echo has public dynamic parameter value',
        ]),
        reason: path,
      );
    }
  });
}
