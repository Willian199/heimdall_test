import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

typedef _PredicateRule<T> = MemberPredicateBuilder Function(T value, {bool strictNullability});
typedef _ConditionRule<T> = HeimdallRule<HeimdallMember> Function(T value, {bool strictNullability});

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/nullable_type_names');

  test('fixtures parse', () {
    Heimdall.code().shouldParse().check(project).assertNoFindings();
  });
  _checkRule(
    project,
    'haveDeclaredFieldTypeName',
    'nullableField',
    'requiredField',
    'String',
    (builder) => builder.haveDeclaredFieldTypeName,
    (builder) => builder.haveDeclaredFieldTypeName,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'notHaveDeclaredFieldTypeName',
    'nullableField',
    'requiredField',
    'String',
    (builder) => builder.notHaveDeclaredFieldTypeName,
    (builder) => builder.notHaveDeclaredFieldTypeName,
    defaultMatches: false,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameEqualToAnyOf',
    'nullableField',
    'requiredField',
    ['Missing', 'String'],
    (builder) => builder.haveDeclaredFieldTypeNameEqualToAnyOf,
    (builder) => builder.haveDeclaredFieldTypeNameEqualToAnyOf,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameEqualToAllOf',
    'nullableField',
    'requiredField',
    ['String', 'String?'],
    (builder) => builder.haveDeclaredFieldTypeNameEqualToAllOf,
    (builder) => builder.haveDeclaredFieldTypeNameEqualToAllOf,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameEqualToNoneOf',
    'nullableField',
    'requiredField',
    ['Missing', 'String'],
    (builder) => builder.haveDeclaredFieldTypeNameEqualToNoneOf,
    (builder) => builder.haveDeclaredFieldTypeNameEqualToNoneOf,
    defaultMatches: false,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameStartingWith',
    'nullableField',
    'requiredField',
    'String?',
    (builder) => builder.haveDeclaredFieldTypeNameStartingWith,
    (builder) => builder.haveDeclaredFieldTypeNameStartingWith,
    defaultMatches: true,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'notHaveDeclaredFieldTypeNameStartingWith',
    'nullableField',
    'requiredField',
    'String?',
    (builder) => builder.notHaveDeclaredFieldTypeNameStartingWith,
    (builder) => builder.notHaveDeclaredFieldTypeNameStartingWith,
    defaultMatches: false,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameStartingWithAnyOf',
    'nullableField',
    'requiredField',
    ['Missing', 'String?'],
    (builder) => builder.haveDeclaredFieldTypeNameStartingWithAnyOf,
    (builder) => builder.haveDeclaredFieldTypeNameStartingWithAnyOf,
    defaultMatches: true,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameStartingWithAllOf',
    'nullableField',
    'requiredField',
    ['Str', 'String?'],
    (builder) => builder.haveDeclaredFieldTypeNameStartingWithAllOf,
    (builder) => builder.haveDeclaredFieldTypeNameStartingWithAllOf,
    defaultMatches: true,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameStartingWithNoneOf',
    'nullableField',
    'requiredField',
    ['Missing', 'String?'],
    (builder) => builder.haveDeclaredFieldTypeNameStartingWithNoneOf,
    (builder) => builder.haveDeclaredFieldTypeNameStartingWithNoneOf,
    defaultMatches: false,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameEndingWith',
    'nullableField',
    'requiredField',
    'String',
    (builder) => builder.haveDeclaredFieldTypeNameEndingWith,
    (builder) => builder.haveDeclaredFieldTypeNameEndingWith,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'notHaveDeclaredFieldTypeNameEndingWith',
    'nullableField',
    'requiredField',
    'String',
    (builder) => builder.notHaveDeclaredFieldTypeNameEndingWith,
    (builder) => builder.notHaveDeclaredFieldTypeNameEndingWith,
    defaultMatches: false,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameEndingWithAnyOf',
    'nullableField',
    'requiredField',
    ['Missing', 'String'],
    (builder) => builder.haveDeclaredFieldTypeNameEndingWithAnyOf,
    (builder) => builder.haveDeclaredFieldTypeNameEndingWithAnyOf,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameEndingWithAllOf',
    'nullableField',
    'requiredField',
    ['ing', 'String'],
    (builder) => builder.haveDeclaredFieldTypeNameEndingWithAllOf,
    (builder) => builder.haveDeclaredFieldTypeNameEndingWithAllOf,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameEndingWithNoneOf',
    'nullableField',
    'requiredField',
    ['Missing', 'String'],
    (builder) => builder.haveDeclaredFieldTypeNameEndingWithNoneOf,
    (builder) => builder.haveDeclaredFieldTypeNameEndingWithNoneOf,
    defaultMatches: false,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameMatching',
    'nullableField',
    'requiredField',
    RegExp(r'^String$'),
    (builder) => builder.haveDeclaredFieldTypeNameMatching,
    (builder) => builder.haveDeclaredFieldTypeNameMatching,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'notHaveDeclaredFieldTypeNameMatching',
    'nullableField',
    'requiredField',
    RegExp(r'^String$'),
    (builder) => builder.notHaveDeclaredFieldTypeNameMatching,
    (builder) => builder.notHaveDeclaredFieldTypeNameMatching,
    defaultMatches: false,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameMatchingAnyOf',
    'nullableField',
    'requiredField',
    [RegExp(r'^Missing$'), RegExp(r'^String$')],
    (builder) => builder.haveDeclaredFieldTypeNameMatchingAnyOf,
    (builder) => builder.haveDeclaredFieldTypeNameMatchingAnyOf,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameMatchingAllOf',
    'nullableField',
    'requiredField',
    [RegExp('^Str'), RegExp(r'^String$')],
    (builder) => builder.haveDeclaredFieldTypeNameMatchingAllOf,
    (builder) => builder.haveDeclaredFieldTypeNameMatchingAllOf,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameMatchingNoneOf',
    'nullableField',
    'requiredField',
    [RegExp(r'^Missing$'), RegExp(r'^String$')],
    (builder) => builder.haveDeclaredFieldTypeNameMatchingNoneOf,
    (builder) => builder.haveDeclaredFieldTypeNameMatchingNoneOf,
    defaultMatches: false,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'haveReturnType',
    'nullableReturn',
    'requiredReturn',
    'String',
    (builder) => builder.haveReturnType,
    (builder) => builder.haveReturnType,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'notHaveReturnType',
    'nullableReturn',
    'requiredReturn',
    'String',
    (builder) => builder.notHaveReturnType,
    (builder) => builder.notHaveReturnType,
    defaultMatches: false,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'haveReturnTypeEqualToAnyOf',
    'nullableReturn',
    'requiredReturn',
    ['Missing', 'String'],
    (builder) => builder.haveReturnTypeEqualToAnyOf,
    (builder) => builder.haveReturnTypeEqualToAnyOf,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'haveReturnTypeEqualToAllOf',
    'nullableReturn',
    'requiredReturn',
    ['String', 'String?'],
    (builder) => builder.haveReturnTypeEqualToAllOf,
    (builder) => builder.haveReturnTypeEqualToAllOf,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'haveReturnTypeEqualToNoneOf',
    'nullableReturn',
    'requiredReturn',
    ['Missing', 'String'],
    (builder) => builder.haveReturnTypeEqualToNoneOf,
    (builder) => builder.haveReturnTypeEqualToNoneOf,
    defaultMatches: false,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'haveReturnTypeNameStartingWith',
    'nullableReturn',
    'requiredReturn',
    'String?',
    (builder) => builder.haveReturnTypeNameStartingWith,
    (builder) => builder.haveReturnTypeNameStartingWith,
    defaultMatches: true,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'notHaveReturnTypeNameStartingWith',
    'nullableReturn',
    'requiredReturn',
    'String?',
    (builder) => builder.notHaveReturnTypeNameStartingWith,
    (builder) => builder.notHaveReturnTypeNameStartingWith,
    defaultMatches: false,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'haveReturnTypeNameStartingWithAnyOf',
    'nullableReturn',
    'requiredReturn',
    ['Missing', 'String?'],
    (builder) => builder.haveReturnTypeNameStartingWithAnyOf,
    (builder) => builder.haveReturnTypeNameStartingWithAnyOf,
    defaultMatches: true,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'haveReturnTypeNameStartingWithAllOf',
    'nullableReturn',
    'requiredReturn',
    ['Str', 'String?'],
    (builder) => builder.haveReturnTypeNameStartingWithAllOf,
    (builder) => builder.haveReturnTypeNameStartingWithAllOf,
    defaultMatches: true,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'haveReturnTypeNameStartingWithNoneOf',
    'nullableReturn',
    'requiredReturn',
    ['Missing', 'String?'],
    (builder) => builder.haveReturnTypeNameStartingWithNoneOf,
    (builder) => builder.haveReturnTypeNameStartingWithNoneOf,
    defaultMatches: false,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'haveReturnTypeNameEndingWith',
    'nullableReturn',
    'requiredReturn',
    'String',
    (builder) => builder.haveReturnTypeNameEndingWith,
    (builder) => builder.haveReturnTypeNameEndingWith,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'notHaveReturnTypeNameEndingWith',
    'nullableReturn',
    'requiredReturn',
    'String',
    (builder) => builder.notHaveReturnTypeNameEndingWith,
    (builder) => builder.notHaveReturnTypeNameEndingWith,
    defaultMatches: false,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'haveReturnTypeNameEndingWithAnyOf',
    'nullableReturn',
    'requiredReturn',
    ['Missing', 'String'],
    (builder) => builder.haveReturnTypeNameEndingWithAnyOf,
    (builder) => builder.haveReturnTypeNameEndingWithAnyOf,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'haveReturnTypeNameEndingWithAllOf',
    'nullableReturn',
    'requiredReturn',
    ['ing', 'String'],
    (builder) => builder.haveReturnTypeNameEndingWithAllOf,
    (builder) => builder.haveReturnTypeNameEndingWithAllOf,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'haveReturnTypeNameEndingWithNoneOf',
    'nullableReturn',
    'requiredReturn',
    ['Missing', 'String'],
    (builder) => builder.haveReturnTypeNameEndingWithNoneOf,
    (builder) => builder.haveReturnTypeNameEndingWithNoneOf,
    defaultMatches: false,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'haveReturnTypeNameMatching',
    'nullableReturn',
    'requiredReturn',
    RegExp(r'^String$'),
    (builder) => builder.haveReturnTypeNameMatching,
    (builder) => builder.haveReturnTypeNameMatching,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'notHaveReturnTypeNameMatching',
    'nullableReturn',
    'requiredReturn',
    RegExp(r'^String$'),
    (builder) => builder.notHaveReturnTypeNameMatching,
    (builder) => builder.notHaveReturnTypeNameMatching,
    defaultMatches: false,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'haveReturnTypeNameMatchingAnyOf',
    'nullableReturn',
    'requiredReturn',
    [RegExp(r'^Missing$'), RegExp(r'^String$')],
    (builder) => builder.haveReturnTypeNameMatchingAnyOf,
    (builder) => builder.haveReturnTypeNameMatchingAnyOf,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'haveReturnTypeNameMatchingAllOf',
    'nullableReturn',
    'requiredReturn',
    [RegExp('^Str'), RegExp(r'^String$')],
    (builder) => builder.haveReturnTypeNameMatchingAllOf,
    (builder) => builder.haveReturnTypeNameMatchingAllOf,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'haveReturnTypeNameMatchingNoneOf',
    'nullableReturn',
    'requiredReturn',
    [RegExp(r'^Missing$'), RegExp(r'^String$')],
    (builder) => builder.haveReturnTypeNameMatchingNoneOf,
    (builder) => builder.haveReturnTypeNameMatchingNoneOf,
    defaultMatches: false,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'receiveParameterTypeName',
    'nullableParameter',
    'requiredParameter',
    'String',
    (builder) => builder.receiveParameterTypeName,
    (builder) => builder.receiveParameterTypeName,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'notReceiveParameterTypeName',
    'nullableParameter',
    'requiredParameter',
    'String',
    (builder) => builder.notReceiveParameterTypeName,
    (builder) => builder.notReceiveParameterTypeName,
    defaultMatches: false,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameAnyOf',
    'nullableParameter',
    'requiredParameter',
    ['Missing', 'String'],
    (builder) => builder.receiveParameterTypeNameAnyOf,
    (builder) => builder.receiveParameterTypeNameAnyOf,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameAllOf',
    'nullableParameter',
    'requiredParameter',
    ['String', 'String?'],
    (builder) => builder.receiveParameterTypeNameAllOf,
    (builder) => builder.receiveParameterTypeNameAllOf,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameNoneOf',
    'nullableParameter',
    'requiredParameter',
    ['Missing', 'String'],
    (builder) => builder.receiveParameterTypeNameNoneOf,
    (builder) => builder.receiveParameterTypeNameNoneOf,
    defaultMatches: false,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameStartingWith',
    'nullableParameter',
    'requiredParameter',
    'String?',
    (builder) => builder.receiveParameterTypeNameStartingWith,
    (builder) => builder.receiveParameterTypeNameStartingWith,
    defaultMatches: true,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'notReceiveParameterTypeNameStartingWith',
    'nullableParameter',
    'requiredParameter',
    'String?',
    (builder) => builder.notReceiveParameterTypeNameStartingWith,
    (builder) => builder.notReceiveParameterTypeNameStartingWith,
    defaultMatches: false,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameStartingWithAnyOf',
    'nullableParameter',
    'requiredParameter',
    ['Missing', 'String?'],
    (builder) => builder.receiveParameterTypeNameStartingWithAnyOf,
    (builder) => builder.receiveParameterTypeNameStartingWithAnyOf,
    defaultMatches: true,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameStartingWithAllOf',
    'nullableParameter',
    'requiredParameter',
    ['Str', 'String?'],
    (builder) => builder.receiveParameterTypeNameStartingWithAllOf,
    (builder) => builder.receiveParameterTypeNameStartingWithAllOf,
    defaultMatches: true,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameStartingWithNoneOf',
    'nullableParameter',
    'requiredParameter',
    ['Missing', 'String?'],
    (builder) => builder.receiveParameterTypeNameStartingWithNoneOf,
    (builder) => builder.receiveParameterTypeNameStartingWithNoneOf,
    defaultMatches: false,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameEndingWith',
    'nullableParameter',
    'requiredParameter',
    'String',
    (builder) => builder.receiveParameterTypeNameEndingWith,
    (builder) => builder.receiveParameterTypeNameEndingWith,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'notReceiveParameterTypeNameEndingWith',
    'nullableParameter',
    'requiredParameter',
    'String',
    (builder) => builder.notReceiveParameterTypeNameEndingWith,
    (builder) => builder.notReceiveParameterTypeNameEndingWith,
    defaultMatches: false,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameEndingWithAnyOf',
    'nullableParameter',
    'requiredParameter',
    ['Missing', 'String'],
    (builder) => builder.receiveParameterTypeNameEndingWithAnyOf,
    (builder) => builder.receiveParameterTypeNameEndingWithAnyOf,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameEndingWithAllOf',
    'nullableParameter',
    'requiredParameter',
    ['ing', 'String'],
    (builder) => builder.receiveParameterTypeNameEndingWithAllOf,
    (builder) => builder.receiveParameterTypeNameEndingWithAllOf,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameEndingWithNoneOf',
    'nullableParameter',
    'requiredParameter',
    ['Missing', 'String'],
    (builder) => builder.receiveParameterTypeNameEndingWithNoneOf,
    (builder) => builder.receiveParameterTypeNameEndingWithNoneOf,
    defaultMatches: false,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameMatching',
    'nullableParameter',
    'requiredParameter',
    RegExp(r'^String$'),
    (builder) => builder.receiveParameterTypeNameMatching,
    (builder) => builder.receiveParameterTypeNameMatching,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'notReceiveParameterTypeNameMatching',
    'nullableParameter',
    'requiredParameter',
    RegExp(r'^String$'),
    (builder) => builder.notReceiveParameterTypeNameMatching,
    (builder) => builder.notReceiveParameterTypeNameMatching,
    defaultMatches: false,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameMatchingAnyOf',
    'nullableParameter',
    'requiredParameter',
    [RegExp(r'^Missing$'), RegExp(r'^String$')],
    (builder) => builder.receiveParameterTypeNameMatchingAnyOf,
    (builder) => builder.receiveParameterTypeNameMatchingAnyOf,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameMatchingAllOf',
    'nullableParameter',
    'requiredParameter',
    [RegExp('^Str'), RegExp(r'^String$')],
    (builder) => builder.receiveParameterTypeNameMatchingAllOf,
    (builder) => builder.receiveParameterTypeNameMatchingAllOf,
    defaultMatches: true,
    strictNullableMatches: false,
    strictRequiredMatches: true,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameMatchingNoneOf',
    'nullableParameter',
    'requiredParameter',
    [RegExp(r'^Missing$'), RegExp(r'^String$')],
    (builder) => builder.receiveParameterTypeNameMatchingNoneOf,
    (builder) => builder.receiveParameterTypeNameMatchingNoneOf,
    defaultMatches: false,
    strictNullableMatches: true,
    strictRequiredMatches: false,
  );
}

void _checkRule<T>(
  HeimdallProject project,
  String method,
  String nullableMember,
  String requiredMember,
  T argument,
  _PredicateRule<T> Function(MemberPredicateBuilder) select,
  _ConditionRule<T> Function(MemberShouldBuilder) require, {
  required bool defaultMatches,
  required bool strictNullableMatches,
  required bool strictRequiredMatches,
}) {
  for (final (member, strictMatches) in [(nullableMember, strictNullableMatches), (requiredMember, strictRequiredMatches)]) {
    for (final strict in <bool?>[null, true, false]) {
      test('$method: $member, strictNullability=$strict', () {
        final matches = strict == true ? strictMatches : defaultMatches;
        final predicate = select(Heimdall.members().that().haveName(member).and());
        final selected = strict == null ? predicate(argument) : predicate(argument, strictNullability: strict);
        final selectedReport = selected.should().haveName(member).allowEmpty().check(project);
        expect(selectedReport.checkedCount, matches ? 1 : 0);
        selectedReport.assertNoFindings();

        final condition = require(Heimdall.members().that().haveName(member).should());
        final rule = strict == null ? condition(argument) : condition(argument, strictNullability: strict);
        final report = rule.check(project);
        expect(report.checkedCount, 1);
        expect(report.hasFindings, !matches);
      });
    }
  }
}
