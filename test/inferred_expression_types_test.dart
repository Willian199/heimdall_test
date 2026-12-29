import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

import 'code_fixtures/type_resolution/inferred_expressions/cases.dart' as native;

Type _read<T>(T Function(native.Cases) read) => T;
Type _bound<T>(T Function(native.Bounded) read) => T;
Type _type<T>() => T;

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/type_resolution/inferred_expressions');
  setUpAll(() => expect(project.parseErrors, isEmpty));
  for (final (name, expected, actual) in [
    ('propertyChain', _type<int?>(), _read((f) => f.propertyChain)),
    ('callChain', _type<int?>(), _read((f) => f.callChain)),
    ('methodChain', _type<String?>(), _read((f) => f.methodChain)),
    ('indexChain', _type<String?>(), _read((f) => f.indexChain)),
    ('invokeChain', _type<String?>(), _read((f) => f.invokeChain)),
    ('indexStart', _type<int?>(), _read((f) => f.indexStart)),
    ('assertedWithin', _type<int?>(), _read((f) => f.assertedWithin)),
    ('assertedOutside', int, _read((f) => f.assertedOutside)),
    ('argumentOnly', int, _read((f) => f.argumentOnly)),
    ('twoBranches', _type<int?>(), _read((f) => f.twoBranches)),
    ('parenthesized', int, _read((f) => f.parenthesized)),
    ('fallbackChain', int, _read((f) => f.fallbackChain)),
    ('aliasFallback', int, _read((f) => f.aliasFallback)),
    ('nullFallback', int, _read((f) => f.nullFallback)),
    ('nullableJoin', _type<num?>(), _read((f) => f.nullableJoin)),
    ('aliasJoin', _type<num?>(), _read((f) => f.aliasJoin)),
    ('negated', int, _read((f) => f.negated)),
    ('inverted', int, _read((f) => f.inverted)),
    ('subtraction', String, _read((f) => f.subtraction)),
    ('dynamicArgument', int, _read((f) => f.dynamicArgument)),
    ('comparison', int, _read((f) => f.comparison)),
    ('regular', int, _read((f) => f.regular)),
    ('converted', int, _read((f) => f.converted)),
    ('adapted', int, _read((f) => f.adapted)),
    ('tearOff', String, _read((f) => f.tearOff)),
    ('mapped', String, _read((f) => f.mapped)),
    ('recordArgument', int, _read((f) => f.recordArgument)),
    ('recordJoin', _type<(num, {String label})>(), _read((f) => f.recordJoin)),
    ('joinedItem', num, _read((f) => f.joinedItem)),
    ('aliasCtor', int, _read((f) => f.aliasCtor)),
    ('aliasNamed', String, _read((f) => f.aliasNamed)),
    ('asyncReturn', _type<Future<int> Function()>(), _read((f) => f.asyncReturn)),
    ('awaitMember', _type<Future<int> Function()>(), _read((f) => f.awaitMember)),
    ('noReturn', dynamic, _read((f) => f.noReturn)),
    ('neverReturns', Never, _read((f) => f.neverReturns)),
    ('boundedGetter', int, _bound((f) => f.boundedGetter)),
    ('boundedMethod', int, _bound((f) => f.boundedMethod)),
  ]) {
    test('$name keeps the compiler type $expected', () {
      expect(actual, expected);
      final member = project.members.singleWhere((m) => m.isField && m.name == name);
      final inferred = project.staticTypes.field(member);
      final spelling = expected == _type<Future<int> Function()>() ? 'Future<int> Function()' : '$expected';
      expect(inferred?.text.replaceAll(' ', ''), spelling.replaceAll(' ', ''));
    });
  }
}
