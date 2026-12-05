import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

typedef _PredicateRule<T> = MemberPredicateBuilder Function(T value, {bool strictNullability});
typedef _ConditionRule<T> = HeimdallRule<HeimdallMember> Function(T value, {bool strictNullability});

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
    for (final (prefix, query, matches, strictMatches) in [
      ('generic', 'State', true, true),
      ('generic', 'State?', true, false),
      ('generic', 'State<Tipo>', true, true),
      ('generic', 'State<Tipo>?', true, false),
      ('generic', 'State<Outro>', false, false),
      ('generic', 'State<dynamic>', false, false),
      ('generic', 'State<List<Tipo>>', false, false),
      ('generic', 'Stat', false, false),
      ('generic', 'StateX', false, false),
      ('raw', 'State', true, true),
      ('raw', 'State<Tipo>', false, false),
      ('nullable', 'State', true, false),
      ('nullable', 'State?', true, true),
      ('nullable', 'State<Tipo>', true, false),
      ('nullable', 'State<Tipo>?', true, true),
      ('nullable', 'State<Outro>?', false, false),
      ('other', 'State', true, true),
      ('other', 'State<Tipo>', false, false),
      ('nested', 'State', true, true),
      ('nested', 'State<List<Tipo?>>', true, true),
      ('nested', 'State<List<Tipo>>', true, false),
      ('nested', 'State<List<Tipo>>?', true, false),
      ('nested', 'State<List<Null>>', false, false),
      ('nested', 'State<List>', false, false),
      ('multiple', 'Pair', true, true),
      ('multiple', 'Pair<Tipo, State<Outro>>', true, true),
      ('multiple', 'Pair<Tipo?, State<Outro?>>', true, false),
      ('multiple', 'Pair<Outro, State<Tipo>>', false, false),
      ('multiple', 'Pair<Tipo>', false, false),
      ('prefixed', 'model.State', true, true),
      ('prefixed', 'model.State<Tipo>', true, true),
      ('prefixed', 'State', family.kind == 'Parameter', family.kind == 'Parameter'),
      ('prefixed', 'model.State<Outro>', false, false),
      ('callback', 'State', false, false),
      ('callback', 'Function', true, true),
      ('record', 'State', false, false),
      ('record', '(State<Tipo>, int)', true, true),
      ('record', '(State<Outro>, int)', false, false),
    ]) {
      for (final strict in <bool?>[null, true, false]) {
        final member = '$prefix${family.kind}';
        test('$member equals $query, strictNullability=$strict', () {
          final expected = strict == true ? strictMatches : matches;
          _expectRule(project, member, query, family.equals, family.requireEquals, matches: expected, strict: strict);
          _expectRule(project, member, query, family.notEquals, family.requireNotEquals, matches: !expected, strict: strict);
        });
      }
    }

    for (final (prefix, queries, anyMatches, allMatches, strictNullableMatches) in [
      ('generic', ['Missing', 'State'], true, false, false),
      ('generic', ['State', 'State<Tipo>'], true, true, true),
      ('generic', ['State', 'State<Outro>'], true, false, false),
      ('generic', ['Missing', 'State<Outro>'], false, false, false),
      ('nullable', ['State', 'State<Tipo>'], true, true, false),
      ('nullable', ['State?', 'State<Tipo>?'], true, true, true),
    ]) {
      for (final strict in <bool?>[null, true, false]) {
        final member = '$prefix${family.kind}';
        test('$member list queries $queries, strictNullability=$strict', () {
          final strictNullable = prefix == 'nullable' && strict == true;
          final any = strictNullable ? strictNullableMatches : anyMatches;
          final all = strictNullable ? strictNullableMatches : allMatches;
          _expectRule(project, member, queries, family.any, family.requireAny, matches: any, strict: strict);
          _expectRule(project, member, queries, family.all, family.requireAll, matches: all, strict: strict);
          _expectRule(project, member, queries, family.none, family.requireNone, matches: !any, strict: strict);
        });
      }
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
      constructor().should().receiveParameterTypeName('State?', strictNullability: true).check(project).assertNoFindings();
      constructor().should().notReceiveParameterTypeName('State', strictNullability: true).check(project).assertNoFindings();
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
  required bool? strict,
}) {
  final predicate = select(Heimdall.members().that().haveName(member).and());
  final selected = strict == null ? predicate(query) : predicate(query, strictNullability: strict);
  final selectionReport = selected.should().haveName(member).allowEmpty().check(project);
  expect(selectionReport.checkedCount, matches ? 1 : 0);
  selectionReport.assertNoFindings();

  final condition = require(Heimdall.members().that().haveName(member).should());
  final rule = strict == null ? condition(query) : condition(query, strictNullability: strict);
  final report = rule.check(project);
  expect(report.checkedCount, 1);
  expect(report.hasFindings, !matches);
}
