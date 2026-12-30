import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

typedef _PredicateRule<T> = MemberPredicateBuilder Function(T value);
typedef _ConditionRule<T> = HeimdallRule<HeimdallMember> Function(T value);

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/generic_type_names');
  final families =
      <
        ({
          String kind,
          _PredicateRule<String> Function(MemberPredicateBuilder) equals,
          _ConditionRule<String> Function(MemberShouldBuilder) requireEquals,
          _PredicateRule<String> Function(MemberPredicateBuilder) notEquals,
          _ConditionRule<String> Function(MemberShouldBuilder) requireNotEquals,
          _PredicateRule<Iterable<String>> Function(MemberPredicateBuilder) any,
          _ConditionRule<Iterable<String>> Function(MemberShouldBuilder) requireAny,
          _PredicateRule<Iterable<String>> Function(MemberPredicateBuilder) all,
          _ConditionRule<Iterable<String>> Function(MemberShouldBuilder) requireAll,
          _PredicateRule<Iterable<String>> Function(MemberPredicateBuilder) none,
          _ConditionRule<Iterable<String>> Function(MemberShouldBuilder) requireNone,
        })
      >[
        (
          kind: 'Field',
          equals: (b) => b.haveDeclaredFieldTypeName,
          requireEquals: (b) => b.haveDeclaredFieldTypeName,
          notEquals: (b) => b.notHaveDeclaredFieldTypeName,
          requireNotEquals: (b) => b.notHaveDeclaredFieldTypeName,
          any: (b) => b.haveDeclaredFieldTypeNameEqualToAnyOf,
          requireAny: (b) => b.haveDeclaredFieldTypeNameEqualToAnyOf,
          all: (b) => b.haveDeclaredFieldTypeNameEqualToAllOf,
          requireAll: (b) => b.haveDeclaredFieldTypeNameEqualToAllOf,
          none: (b) => b.haveDeclaredFieldTypeNameEqualToNoneOf,
          requireNone: (b) => b.haveDeclaredFieldTypeNameEqualToNoneOf,
        ),
        (
          kind: 'Return',
          equals: (b) => b.haveReturnType,
          requireEquals: (b) => b.haveReturnType,
          notEquals: (b) => b.notHaveReturnType,
          requireNotEquals: (b) => b.notHaveReturnType,
          any: (b) => b.haveReturnTypeEqualToAnyOf,
          requireAny: (b) => b.haveReturnTypeEqualToAnyOf,
          all: (b) => b.haveReturnTypeEqualToAllOf,
          requireAll: (b) => b.haveReturnTypeEqualToAllOf,
          none: (b) => b.haveReturnTypeEqualToNoneOf,
          requireNone: (b) => b.haveReturnTypeEqualToNoneOf,
        ),
        (
          kind: 'Parameter',
          equals: (b) => b.receiveParameterTypeName,
          requireEquals: (b) => b.receiveParameterTypeName,
          notEquals: (b) => b.notReceiveParameterTypeName,
          requireNotEquals: (b) => b.notReceiveParameterTypeName,
          any: (b) => b.receiveParameterTypeNameAnyOf,
          requireAny: (b) => b.receiveParameterTypeNameAnyOf,
          all: (b) => b.receiveParameterTypeNameAllOf,
          requireAll: (b) => b.receiveParameterTypeNameAllOf,
          none: (b) => b.receiveParameterTypeNameNoneOf,
          requireNone: (b) => b.receiveParameterTypeNameNoneOf,
        ),
      ];

  test('fixtures parse', () {
    Heimdall.code().shouldParse().check(project).assertNoFindings();
  });

  for (final family in families) {
    for (final (prefix, query, matches) in [
      ('generic', 'State', true),
      ('generic', 'State?', false),
      ('generic', 'State!', true),
      ('generic', 'State<Tipo>', true),
      ('generic', 'State<Tipo>?', false),
      ('generic', 'State<Tipo>!', true),
      ('generic', 'State<Outro>', false),
      ('generic', 'State<dynamic>', false),
      ('generic', 'State<List<Tipo>>', false),
      ('generic', 'Stat', false),
      ('generic', 'StateX', false),
      ('raw', 'State', true),
      ('raw', 'State<Tipo>', false),
      ('nullable', 'State', true),
      ('nullable', 'State!', false),
      ('nullable', 'State?', true),
      ('nullable', 'State<Tipo>', true),
      ('nullable', 'State<Tipo>!', false),
      ('nullable', 'State<Tipo>?', true),
      ('nullable', 'State<Outro>?', false),
      ('other', 'State', true),
      ('other', 'State<Tipo>', false),
      ('nested', 'State', true),
      ('nested', 'State<List<Tipo?>>', true),
      ('nested', 'State<List<Tipo>>', true),
      ('nested', 'State<List<Tipo!>>', false),
      ('nested', 'State<List<Tipo>>?', false),
      ('nested', 'State<List<Tipo>>!', true),
      ('nested', 'State<List<Null>>', false),
      ('nested', 'State<List>', false),
      ('multiple', 'Pair', true),
      ('multiple', 'Pair<Tipo, State<Outro>>', true),
      ('multiple', 'Pair<Tipo?, State<Outro?>>', false),
      ('multiple', 'Pair<Tipo!, State<Outro!>>', true),
      ('multiple', 'Pair<Outro, State<Tipo>>', false),
      ('multiple', 'Pair<Tipo>', false),
      ('prefixed', 'model.State', true),
      ('prefixed', 'model.State<Tipo>', true),
      ('prefixed', 'State', family.kind == 'Parameter'),
      ('prefixed', 'model.State<Outro>', false),
      ('callback', 'State', false),
      ('callback', 'Function', true),
      ('record', 'State', false),
      ('record', '(State<Tipo>, int)', true),
      ('record', '(State<Outro>, int)', false),
    ]) {
      final member = '$prefix${family.kind}';
      test('$member equals $query', () {
        _expectRule(project, member, query, family.equals, family.requireEquals, matches: matches);
        _expectRule(project, member, query, family.notEquals, family.requireNotEquals, matches: !matches);
      });
    }

    for (final (prefix, queries, anyMatches, allMatches) in [
      ('generic', ['Missing', 'State'], true, false),
      ('generic', ['State', 'State<Tipo>'], true, true),
      ('generic', ['State', 'State<Outro>'], true, false),
      ('generic', ['Missing', 'State<Outro>'], false, false),
      ('nullable', ['State', 'State<Tipo>'], true, true),
      ('nullable', ['State?', 'State<Tipo>?'], true, true),
    ]) {
      final member = '$prefix${family.kind}';
      test('$member list queries $queries', () {
        _expectRule(project, member, queries, family.any, family.requireAny, matches: anyMatches);
        _expectRule(project, member, queries, family.all, family.requireAll, matches: allMatches);
        _expectRule(project, member, queries, family.none, family.requireNone, matches: !anyMatches);
      });
    }
  }

  for (final owner in ['GenericTypeNames', 'GenericChild']) {
    test('$owner constructor parameters match bare and instantiated generic names', () {
      MemberPredicateBuilder constructor() => Heimdall.constructors().that().areDeclaredInClassesThat(
        HeimdallPredicate('declared in $owner', (item, _) => item.name == owner),
      );
      constructor().should().receiveParameterTypeName('State').check(project).assertNoFindings();
      constructor().should().receiveParameterTypeName('State<Tipo>').check(project).assertNoFindings();
      constructor().should().notReceiveParameterTypeName('State<Outro>').check(project).assertNoFindings();
      constructor().should().receiveParameterTypeName('State?').check(project).assertNoFindings();
      constructor().should().notReceiveParameterTypeName('State!').check(project).assertNoFindings();
      final selected = constructor().and().receiveParameterTypeName('State').should().receiveParameterTypeName('State<Tipo>').check(project);
      expect(selected.checkedCount, 1);
      selected.assertNoFindings();
    });
  }
}

void _expectRule<T>(
  HeimdallProject project,
  String member,
  T query,
  _PredicateRule<T> Function(MemberPredicateBuilder) select,
  _ConditionRule<T> Function(MemberShouldBuilder) require, {
  required bool matches,
}) {
  final predicate = select(Heimdall.members().that().haveName(member).and());
  final selected = predicate(query);
  final selectionReport = selected.should().haveName(member).allowEmpty().check(project);
  expect(selectionReport.checkedCount, matches ? 1 : 0);
  selectionReport.assertNoFindings();

  final condition = require(Heimdall.members().that().haveName(member).should());
  final rule = condition(query);
  final report = rule.check(project);
  expect(report.checkedCount, 1);
  expect(report.hasFindings, !matches);
}
