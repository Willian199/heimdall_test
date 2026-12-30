import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

typedef _PredicateRule<T> = MemberPredicateBuilder Function(T value);
typedef _ConditionRule<T> = HeimdallRule<HeimdallMember> Function(T value);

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
    nullableMatches: true,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'notHaveDeclaredFieldTypeName',
    'nullableField',
    'requiredField',
    'String',
    (builder) => builder.notHaveDeclaredFieldTypeName,
    (builder) => builder.notHaveDeclaredFieldTypeName,
    nullableMatches: false,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameEqualToAnyOf',
    'nullableField',
    'requiredField',
    ['Missing', 'String'],
    (builder) => builder.haveDeclaredFieldTypeNameEqualToAnyOf,
    (builder) => builder.haveDeclaredFieldTypeNameEqualToAnyOf,
    nullableMatches: true,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameEqualToAllOf',
    'nullableField',
    'requiredField',
    ['String', 'String?'],
    (builder) => builder.haveDeclaredFieldTypeNameEqualToAllOf,
    (builder) => builder.haveDeclaredFieldTypeNameEqualToAllOf,
    nullableMatches: true,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameEqualToNoneOf',
    'nullableField',
    'requiredField',
    ['Missing', 'String'],
    (builder) => builder.haveDeclaredFieldTypeNameEqualToNoneOf,
    (builder) => builder.haveDeclaredFieldTypeNameEqualToNoneOf,
    nullableMatches: false,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameStartingWith',
    'nullableField',
    'requiredField',
    'String?',
    (builder) => builder.haveDeclaredFieldTypeNameStartingWith,
    (builder) => builder.haveDeclaredFieldTypeNameStartingWith,
    nullableMatches: true,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'notHaveDeclaredFieldTypeNameStartingWith',
    'nullableField',
    'requiredField',
    'String?',
    (builder) => builder.notHaveDeclaredFieldTypeNameStartingWith,
    (builder) => builder.notHaveDeclaredFieldTypeNameStartingWith,
    nullableMatches: false,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameStartingWithAnyOf',
    'nullableField',
    'requiredField',
    ['Missing', 'String?'],
    (builder) => builder.haveDeclaredFieldTypeNameStartingWithAnyOf,
    (builder) => builder.haveDeclaredFieldTypeNameStartingWithAnyOf,
    nullableMatches: true,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameStartingWithAllOf',
    'nullableField',
    'requiredField',
    ['Str', 'String?'],
    (builder) => builder.haveDeclaredFieldTypeNameStartingWithAllOf,
    (builder) => builder.haveDeclaredFieldTypeNameStartingWithAllOf,
    nullableMatches: true,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameStartingWithNoneOf',
    'nullableField',
    'requiredField',
    ['Missing', 'String?'],
    (builder) => builder.haveDeclaredFieldTypeNameStartingWithNoneOf,
    (builder) => builder.haveDeclaredFieldTypeNameStartingWithNoneOf,
    nullableMatches: false,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameEndingWith',
    'nullableField',
    'requiredField',
    'String',
    (builder) => builder.haveDeclaredFieldTypeNameEndingWith,
    (builder) => builder.haveDeclaredFieldTypeNameEndingWith,
    nullableMatches: false,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'notHaveDeclaredFieldTypeNameEndingWith',
    'nullableField',
    'requiredField',
    'String',
    (builder) => builder.notHaveDeclaredFieldTypeNameEndingWith,
    (builder) => builder.notHaveDeclaredFieldTypeNameEndingWith,
    nullableMatches: true,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameEndingWithAnyOf',
    'nullableField',
    'requiredField',
    ['Missing', 'String'],
    (builder) => builder.haveDeclaredFieldTypeNameEndingWithAnyOf,
    (builder) => builder.haveDeclaredFieldTypeNameEndingWithAnyOf,
    nullableMatches: false,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameEndingWithAllOf',
    'nullableField',
    'requiredField',
    ['ing', 'String'],
    (builder) => builder.haveDeclaredFieldTypeNameEndingWithAllOf,
    (builder) => builder.haveDeclaredFieldTypeNameEndingWithAllOf,
    nullableMatches: false,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameEndingWithNoneOf',
    'nullableField',
    'requiredField',
    ['Missing', 'String'],
    (builder) => builder.haveDeclaredFieldTypeNameEndingWithNoneOf,
    (builder) => builder.haveDeclaredFieldTypeNameEndingWithNoneOf,
    nullableMatches: true,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameMatching',
    'nullableField',
    'requiredField',
    RegExp(r'^String$'),
    (builder) => builder.haveDeclaredFieldTypeNameMatching,
    (builder) => builder.haveDeclaredFieldTypeNameMatching,
    nullableMatches: false,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'notHaveDeclaredFieldTypeNameMatching',
    'nullableField',
    'requiredField',
    RegExp(r'^String$'),
    (builder) => builder.notHaveDeclaredFieldTypeNameMatching,
    (builder) => builder.notHaveDeclaredFieldTypeNameMatching,
    nullableMatches: true,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameMatchingAnyOf',
    'nullableField',
    'requiredField',
    [RegExp(r'^Missing$'), RegExp(r'^String$')],
    (builder) => builder.haveDeclaredFieldTypeNameMatchingAnyOf,
    (builder) => builder.haveDeclaredFieldTypeNameMatchingAnyOf,
    nullableMatches: false,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameMatchingAllOf',
    'nullableField',
    'requiredField',
    [RegExp('^Str'), RegExp(r'^String$')],
    (builder) => builder.haveDeclaredFieldTypeNameMatchingAllOf,
    (builder) => builder.haveDeclaredFieldTypeNameMatchingAllOf,
    nullableMatches: false,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'haveDeclaredFieldTypeNameMatchingNoneOf',
    'nullableField',
    'requiredField',
    [RegExp(r'^Missing$'), RegExp(r'^String$')],
    (builder) => builder.haveDeclaredFieldTypeNameMatchingNoneOf,
    (builder) => builder.haveDeclaredFieldTypeNameMatchingNoneOf,
    nullableMatches: true,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'haveReturnType',
    'nullableReturn',
    'requiredReturn',
    'String',
    (builder) => builder.haveReturnType,
    (builder) => builder.haveReturnType,
    nullableMatches: true,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'notHaveReturnType',
    'nullableReturn',
    'requiredReturn',
    'String',
    (builder) => builder.notHaveReturnType,
    (builder) => builder.notHaveReturnType,
    nullableMatches: false,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'haveReturnTypeEqualToAnyOf',
    'nullableReturn',
    'requiredReturn',
    ['Missing', 'String'],
    (builder) => builder.haveReturnTypeEqualToAnyOf,
    (builder) => builder.haveReturnTypeEqualToAnyOf,
    nullableMatches: true,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'haveReturnTypeEqualToAllOf',
    'nullableReturn',
    'requiredReturn',
    ['String', 'String?'],
    (builder) => builder.haveReturnTypeEqualToAllOf,
    (builder) => builder.haveReturnTypeEqualToAllOf,
    nullableMatches: true,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'haveReturnTypeEqualToNoneOf',
    'nullableReturn',
    'requiredReturn',
    ['Missing', 'String'],
    (builder) => builder.haveReturnTypeEqualToNoneOf,
    (builder) => builder.haveReturnTypeEqualToNoneOf,
    nullableMatches: false,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'haveReturnTypeNameStartingWith',
    'nullableReturn',
    'requiredReturn',
    'String?',
    (builder) => builder.haveReturnTypeNameStartingWith,
    (builder) => builder.haveReturnTypeNameStartingWith,
    nullableMatches: true,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'notHaveReturnTypeNameStartingWith',
    'nullableReturn',
    'requiredReturn',
    'String?',
    (builder) => builder.notHaveReturnTypeNameStartingWith,
    (builder) => builder.notHaveReturnTypeNameStartingWith,
    nullableMatches: false,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'haveReturnTypeNameStartingWithAnyOf',
    'nullableReturn',
    'requiredReturn',
    ['Missing', 'String?'],
    (builder) => builder.haveReturnTypeNameStartingWithAnyOf,
    (builder) => builder.haveReturnTypeNameStartingWithAnyOf,
    nullableMatches: true,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'haveReturnTypeNameStartingWithAllOf',
    'nullableReturn',
    'requiredReturn',
    ['Str', 'String?'],
    (builder) => builder.haveReturnTypeNameStartingWithAllOf,
    (builder) => builder.haveReturnTypeNameStartingWithAllOf,
    nullableMatches: true,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'haveReturnTypeNameStartingWithNoneOf',
    'nullableReturn',
    'requiredReturn',
    ['Missing', 'String?'],
    (builder) => builder.haveReturnTypeNameStartingWithNoneOf,
    (builder) => builder.haveReturnTypeNameStartingWithNoneOf,
    nullableMatches: false,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'haveReturnTypeNameEndingWith',
    'nullableReturn',
    'requiredReturn',
    'String',
    (builder) => builder.haveReturnTypeNameEndingWith,
    (builder) => builder.haveReturnTypeNameEndingWith,
    nullableMatches: false,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'notHaveReturnTypeNameEndingWith',
    'nullableReturn',
    'requiredReturn',
    'String',
    (builder) => builder.notHaveReturnTypeNameEndingWith,
    (builder) => builder.notHaveReturnTypeNameEndingWith,
    nullableMatches: true,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'haveReturnTypeNameEndingWithAnyOf',
    'nullableReturn',
    'requiredReturn',
    ['Missing', 'String'],
    (builder) => builder.haveReturnTypeNameEndingWithAnyOf,
    (builder) => builder.haveReturnTypeNameEndingWithAnyOf,
    nullableMatches: false,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'haveReturnTypeNameEndingWithAllOf',
    'nullableReturn',
    'requiredReturn',
    ['ing', 'String'],
    (builder) => builder.haveReturnTypeNameEndingWithAllOf,
    (builder) => builder.haveReturnTypeNameEndingWithAllOf,
    nullableMatches: false,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'haveReturnTypeNameEndingWithNoneOf',
    'nullableReturn',
    'requiredReturn',
    ['Missing', 'String'],
    (builder) => builder.haveReturnTypeNameEndingWithNoneOf,
    (builder) => builder.haveReturnTypeNameEndingWithNoneOf,
    nullableMatches: true,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'haveReturnTypeNameMatching',
    'nullableReturn',
    'requiredReturn',
    RegExp(r'^String$'),
    (builder) => builder.haveReturnTypeNameMatching,
    (builder) => builder.haveReturnTypeNameMatching,
    nullableMatches: false,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'notHaveReturnTypeNameMatching',
    'nullableReturn',
    'requiredReturn',
    RegExp(r'^String$'),
    (builder) => builder.notHaveReturnTypeNameMatching,
    (builder) => builder.notHaveReturnTypeNameMatching,
    nullableMatches: true,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'haveReturnTypeNameMatchingAnyOf',
    'nullableReturn',
    'requiredReturn',
    [RegExp(r'^Missing$'), RegExp(r'^String$')],
    (builder) => builder.haveReturnTypeNameMatchingAnyOf,
    (builder) => builder.haveReturnTypeNameMatchingAnyOf,
    nullableMatches: false,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'haveReturnTypeNameMatchingAllOf',
    'nullableReturn',
    'requiredReturn',
    [RegExp('^Str'), RegExp(r'^String$')],
    (builder) => builder.haveReturnTypeNameMatchingAllOf,
    (builder) => builder.haveReturnTypeNameMatchingAllOf,
    nullableMatches: false,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'haveReturnTypeNameMatchingNoneOf',
    'nullableReturn',
    'requiredReturn',
    [RegExp(r'^Missing$'), RegExp(r'^String$')],
    (builder) => builder.haveReturnTypeNameMatchingNoneOf,
    (builder) => builder.haveReturnTypeNameMatchingNoneOf,
    nullableMatches: true,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'receiveParameterTypeName',
    'nullableParameter',
    'requiredParameter',
    'String',
    (builder) => builder.receiveParameterTypeName,
    (builder) => builder.receiveParameterTypeName,
    nullableMatches: true,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'notReceiveParameterTypeName',
    'nullableParameter',
    'requiredParameter',
    'String',
    (builder) => builder.notReceiveParameterTypeName,
    (builder) => builder.notReceiveParameterTypeName,
    nullableMatches: false,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameAnyOf',
    'nullableParameter',
    'requiredParameter',
    ['Missing', 'String'],
    (builder) => builder.receiveParameterTypeNameAnyOf,
    (builder) => builder.receiveParameterTypeNameAnyOf,
    nullableMatches: true,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameAllOf',
    'nullableParameter',
    'requiredParameter',
    ['String', 'String?'],
    (builder) => builder.receiveParameterTypeNameAllOf,
    (builder) => builder.receiveParameterTypeNameAllOf,
    nullableMatches: true,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameNoneOf',
    'nullableParameter',
    'requiredParameter',
    ['Missing', 'String'],
    (builder) => builder.receiveParameterTypeNameNoneOf,
    (builder) => builder.receiveParameterTypeNameNoneOf,
    nullableMatches: false,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameStartingWith',
    'nullableParameter',
    'requiredParameter',
    'String?',
    (builder) => builder.receiveParameterTypeNameStartingWith,
    (builder) => builder.receiveParameterTypeNameStartingWith,
    nullableMatches: true,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'notReceiveParameterTypeNameStartingWith',
    'nullableParameter',
    'requiredParameter',
    'String?',
    (builder) => builder.notReceiveParameterTypeNameStartingWith,
    (builder) => builder.notReceiveParameterTypeNameStartingWith,
    nullableMatches: false,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameStartingWithAnyOf',
    'nullableParameter',
    'requiredParameter',
    ['Missing', 'String?'],
    (builder) => builder.receiveParameterTypeNameStartingWithAnyOf,
    (builder) => builder.receiveParameterTypeNameStartingWithAnyOf,
    nullableMatches: true,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameStartingWithAllOf',
    'nullableParameter',
    'requiredParameter',
    ['Str', 'String?'],
    (builder) => builder.receiveParameterTypeNameStartingWithAllOf,
    (builder) => builder.receiveParameterTypeNameStartingWithAllOf,
    nullableMatches: true,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameStartingWithNoneOf',
    'nullableParameter',
    'requiredParameter',
    ['Missing', 'String?'],
    (builder) => builder.receiveParameterTypeNameStartingWithNoneOf,
    (builder) => builder.receiveParameterTypeNameStartingWithNoneOf,
    nullableMatches: false,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameEndingWith',
    'nullableParameter',
    'requiredParameter',
    'String',
    (builder) => builder.receiveParameterTypeNameEndingWith,
    (builder) => builder.receiveParameterTypeNameEndingWith,
    nullableMatches: false,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'notReceiveParameterTypeNameEndingWith',
    'nullableParameter',
    'requiredParameter',
    'String',
    (builder) => builder.notReceiveParameterTypeNameEndingWith,
    (builder) => builder.notReceiveParameterTypeNameEndingWith,
    nullableMatches: true,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameEndingWithAnyOf',
    'nullableParameter',
    'requiredParameter',
    ['Missing', 'String'],
    (builder) => builder.receiveParameterTypeNameEndingWithAnyOf,
    (builder) => builder.receiveParameterTypeNameEndingWithAnyOf,
    nullableMatches: false,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameEndingWithAllOf',
    'nullableParameter',
    'requiredParameter',
    ['ing', 'String'],
    (builder) => builder.receiveParameterTypeNameEndingWithAllOf,
    (builder) => builder.receiveParameterTypeNameEndingWithAllOf,
    nullableMatches: false,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameEndingWithNoneOf',
    'nullableParameter',
    'requiredParameter',
    ['Missing', 'String'],
    (builder) => builder.receiveParameterTypeNameEndingWithNoneOf,
    (builder) => builder.receiveParameterTypeNameEndingWithNoneOf,
    nullableMatches: true,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameMatching',
    'nullableParameter',
    'requiredParameter',
    RegExp(r'^String$'),
    (builder) => builder.receiveParameterTypeNameMatching,
    (builder) => builder.receiveParameterTypeNameMatching,
    nullableMatches: false,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'notReceiveParameterTypeNameMatching',
    'nullableParameter',
    'requiredParameter',
    RegExp(r'^String$'),
    (builder) => builder.notReceiveParameterTypeNameMatching,
    (builder) => builder.notReceiveParameterTypeNameMatching,
    nullableMatches: true,
    requiredMatches: false,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameMatchingAnyOf',
    'nullableParameter',
    'requiredParameter',
    [RegExp(r'^Missing$'), RegExp(r'^String$')],
    (builder) => builder.receiveParameterTypeNameMatchingAnyOf,
    (builder) => builder.receiveParameterTypeNameMatchingAnyOf,
    nullableMatches: false,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameMatchingAllOf',
    'nullableParameter',
    'requiredParameter',
    [RegExp('^Str'), RegExp(r'^String$')],
    (builder) => builder.receiveParameterTypeNameMatchingAllOf,
    (builder) => builder.receiveParameterTypeNameMatchingAllOf,
    nullableMatches: false,
    requiredMatches: true,
  );
  _checkRule(
    project,
    'receiveParameterTypeNameMatchingNoneOf',
    'nullableParameter',
    'requiredParameter',
    [RegExp(r'^Missing$'), RegExp(r'^String$')],
    (builder) => builder.receiveParameterTypeNameMatchingNoneOf,
    (builder) => builder.receiveParameterTypeNameMatchingNoneOf,
    nullableMatches: true,
    requiredMatches: false,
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
  required bool nullableMatches,
  required bool requiredMatches,
}) {
  for (final (member, matches) in [(nullableMember, nullableMatches), (requiredMember, requiredMatches)]) {
    test('$method: $member', () {
      final predicate = select(Heimdall.members().that().haveName(member).and());
      final selected = predicate(argument);
      final selectedReport = selected.should().haveName(member).allowEmpty().check(project);
      expect(selectedReport.checkedCount, matches ? 1 : 0);
      selectedReport.assertNoFindings();

      final condition = require(Heimdall.members().that().haveName(member).should());
      final rule = condition(argument);
      final report = rule.check(project);
      expect(report.checkedCount, 1);
      expect(report.hasFindings, !matches);
    });
  }
}
