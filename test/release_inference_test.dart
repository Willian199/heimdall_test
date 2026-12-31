import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/release_inference');
  setUpAll(() => expect(project.parseErrors, isEmpty));
  const fields = {
    'narrowerValue': 'int',
    'numericIncrement': 'int',
    'doubleIncrement': 'double',
    'plainAssignment': 'int',
    'conditionalFunction': 'int Function()?',
    'addition': 'double',
    'coalesce': 'num',
    'compoundDivision': 'double',
    'compoundCustom': 'Small',
    'compoundIndex': 'Small',
    'compoundGetter': 'Small',
    'prefixIncrement': 'SmallCounter',
    'prefixDecrement': 'SmallCounter',
    'prefixIndex': 'Small',
    'prefixGetter': 'Small',
    'explicitNew': 'Box',
    'explicitConst': 'Box',
    'explicitNamedGeneric': 'GenericBox<int>',
    'inferredInputTearoff': 'int',
    'inferredInputClosure': 'int',
    'inputBoundValue': 'int',
    'namedConsumer': 'int',
    'optionalConsumer': 'int',
    'inferredNullable': 'int!',
    'nestedNullableInput': 'int!',
    'recordNullableInference': 'int!',
    'futureNullableInference': 'int!',
    'nullableConstructor': 'Holder<int!>',
    'inferenceOrder': 'int',
    'inferenceOrderMethod': 'String',
    'constructorOrder': 'Choice<int>',
    'functionJoin': 'Object Function()',
    'functionList': 'List<Object Function()>',
    'closureInputJoin': 'Object Function(Never)',
    'closureOptionalJoin': 'num Function([Never])',
    'closureNamedJoin': 'num Function({Never x})',
    'functionGeneric': 'Object? Function<T>(T)',
    'recordBranch': '(int, Object Function())',
    'functionValuedMap': 'Map<String, Object Function()>',
    'functionMapKey': 'Map<Object Function(), int>',
    'nullElement': 'List<Never>',
    'nullMapKey': 'Map<Never, int>',
    'nullMapValue': 'Map<String, Never>',
    'nullAwareSet': 'Set<Never>',
    'nullAwareMixedList': 'List<int!>',
    'nullAwareRecordList': 'List<(int,)!>',
    'promotedReturn': 'String Function(Object)',
    'promotedNull': 'String! Function(String?)',
    'promotedCast': 'String Function(Object)',
    'promotedConditional': 'String Function(Object)',
    'promotedTypeParameter': 'T! Function<T extends Object>(T?)',
    'promotedList': 'List<String> Function(Object)',
    'promotedRecord': '(String,) Function(Object)',
    'prefixed': 'Mark',
    'generic': 'Mark<int>',
    'alias': 'Alias',
    'postfix': 'Counter',
    'postfixMinus': 'Counter',
    'readsAcrossWrite': '(String, Object, Object) Function(Object, Object)',
    'independentPromotions': '(Object, int) Function(Object, Object, Object)',
    'reassigned': 'Object Function(Object, Object)',
    'shadowed': 'Object Function(Object, Object)',
    'multiply': 'Derived<bool>',
    'divide': 'Derived<bool>',
    'truncate': 'Derived<bool>',
    'modulo': 'Derived<bool>',
    'xor': 'Derived<bool>',
    'and': 'Derived<bool>',
    'or': 'Derived<bool>',
    'shiftLeft': 'Derived<bool>',
    'shiftRight': 'Derived<bool>',
    'unsigned': 'Derived<bool>',
    'compare': 'bool',
    'invert': 'bool',
    'negate': 'bool',
  };
  for (final field in fields.entries) {
    test('infer ${field.key}', () {
      final report = Heimdall.fields().that().haveName(field.key).should().haveDeclaredFieldTypeName(field.value).check(project);
      expect(report.checkedCount, 1);
      report.assertNoFindings();
    });
  }
  for (final mode in TypeResolution.values) {
    test('named annotations in ${mode.name}', () {
      for (final name in ['Named', 'GenericNamed', 'Prefixed', 'PrefixedNamed', 'PrefixedGeneric', 'Aliased']) {
        final expected = name == 'Aliased' ? 'Alias' : 'Mark';
        final selected = Heimdall.classes().that().haveTypeName(name);
        selected.should().beAnnotatedWith(expected, resolution: mode).check(project).assertNoFindings();
        selected.should().notBeAnnotatedWith('named', resolution: mode).check(project).assertNoFindings();
        selected.should().beAnnotatedWithTypeNameMatching(RegExp('^$expected'), resolution: mode).check(project).assertNoFindings();
      }
      final report = Heimdall.classes()
          .that()
          .areAnnotatedWith('Mark', resolution: mode)
          .should()
          .beAnnotatedWith('Mark', resolution: mode)
          .check(project);
      expect(report.checkedCount, greaterThanOrEqualTo(5));
    });
  }
  for (final method in ['unqualifiedStatic', 'unqualifiedInstance', 'local', 'shadow']) {
    test('static binding in $method', () {
      final report = Heimdall.methods().that().haveName(method).should().callStaticMethod('StaticCalls', 'target').check(project);
      expect(report.checkedCount, 1);
      expect(report.findings, hasLength(method.startsWith('unqualified') ? 0 : 1));
    });
  }
}
