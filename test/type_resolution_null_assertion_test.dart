import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/type_assignability.dart';
import 'package:heimdall_test/src/util/type_use.dart';
import 'package:test/test.dart';

import 'code_fixtures/type_resolution/assertions/cases.dart' as native;

void main() {
  final project = const HeimdallFileImporter(useCache: false).importPath('test/code_fixtures/type_resolution/assertions');
  final resolver = project.staticTypes;
  HeimdallMember field(String name) => project.members.singleWhere((member) => member.isField && member.name == name);

  bool matches(String name, String query, {bool allowDowncast = false}) => Heimdall.fields()
      .that()
      .haveName(name)
      .should()
      .haveDeclaredFieldTypeAssignableTo(query, allowDynamicDowncast: allowDowncast)
      .check(project)
      .findings
      .isEmpty;

  test('the fixture returns the same value and rejects null at both assertions', () {
    final holder = native.Holder<native.Token?>(native.Token());
    expect(holder.callback(), same(holder.asserted));
    final empty = native.Holder<native.Token?>(null);
    expect(() => empty.asserted, throwsA(isA<TypeError>()));
    expect(empty.callback, throwsA(isA<TypeError>()));
  });

  for (final (name, type) in [
    ('plain', 'Token'),
    ('alias', 'Token'),
    ('imported', 'Token'),
    ('list', 'List<Token?>'),
    ('callbackValue', 'Function'),
    ('record', '(Token?,)'),
    ('fromGeneric', 'Token'),
    ('fromInvocation', 'Token'),
    ('genericCallback', 'Token'),
    ('dynamicBang', 'dynamic'),
    ('neverBang', 'Never'),
    ('negated', 'bool'),
  ]) {
    test('$name excludes null while keeping its scoped type', () {
      final member = field(name);
      expect(resolver.name(resolver.field(member)), type);
      expect(resolver.fieldIsNullable(member), isFalse);
    });
  }

  test('inference accepts both FutureOr branches and honors the inner generic function binder', () {
    for (final (name, expected) in [('fromFuture', 'Token'), ('fromUnion', 'Token?'), ('fromImmediate', 'Token'), ('shadowed', 'Token')]) {
      expect(resolver.name(resolver.field(field(name))), expected, reason: name);
    }
  });

  test('an assertion does not change the scope of the alias target', () {
    expect(matches('imported', 'dep.Token!'), isTrue);
    expect(matches('imported', 'Token!'), isFalse);
    expect(matches('imported', 'dep.Token?'), isFalse);
  });

  test('inner results, explicit declarations and unknown operands remain independent', () {
    for (final name in ['element', 'recordItem', 'explicit', 'callbackResult', 'dynamicAccess', 'dynamicCall']) {
      expect(resolver.fieldIsNullable(field(name)), isTrue, reason: name);
    }
    expect(resolver.field(field('unknown')), isNull);
    expect(matches('dynamicBang', 'Token!'), isFalse);
    expect(matches('dynamicBang', 'Token!', allowDowncast: true), isTrue);
    expect(matches('list', 'List<Token?>!'), isTrue);
    expect(matches('list', 'List<Token!>!'), isFalse);
  });

  test('null exclusion survives substitution and keeps the original type variable', () {
    final member = field('asserted');
    final use = resolver.field(member)!;
    expect(use.name, 'T');
    expect(resolver.fieldIsNullable(member), isFalse);
    final concrete = use.substitute(
      substitutions: {'T': TypeUse.parse(text: 'Token?', source: member.owner.node)},
    );
    expect(TypeAssignability.acceptsNull(concrete, project), isFalse);
    expect(matches('fromGeneric', 'Token!'), isTrue);
    expect(matches('fromInvocation', 'Token!'), isTrue);
  });

  test('asserting FutureOr excludes null from the value branch only', () {
    final member = field('assertedUnion');
    final use = resolver.field(member)!;
    expect(resolver.fieldIsNullable(member), isFalse);
    expect(TypeAssignability.isAssignableTypeUse(use, TypeUse.parse(text: 'Object', source: member.owner.node), project), isTrue);
    expect(matches('assertedUnion', 'Future<Token?>!'), isFalse);
    expect(matches('assertedNull', 'Future<Null>!'), isTrue);
    expect(matches('assertedBottom', 'Future<Never?>!'), isTrue);
    expect(matches('assertedBottom', 'Future<Never!>!'), isFalse);
  });

  test('a conditional excludes null only when both paths do', () {
    final hierarchy = StaticTypeHierarchy(project);
    final asserted = resolver.field(field('assertedUnion'))!;
    final dynamicValue = resolver.field(field('dynamicBang'))!;
    final nullable = resolver.field(field('explicit'))!;
    final bottom = TypeUse.parse(text: 'Never?', source: nullable.source);

    expect(hierarchy.acceptsNull(hierarchy.commonType(asserted, asserted)!), isFalse);
    expect(hierarchy.acceptsNull(hierarchy.commonType(dynamicValue, nullable)!), isTrue);
    expect(hierarchy.acceptsNull(hierarchy.commonType(nullable, dynamicValue)!), isTrue);
    expect(hierarchy.acceptsNull(hierarchy.commonType(bottom, asserted)!), isTrue);
  });

  test('a permitted legacy callback participates in mixin inference only in its own scope', () {
    const path = 'test/code_fixtures/type_resolution/external/app';
    final allowed = HeimdallFileImporter(
      useCache: false,
      referenceOptions: ReferenceImportOptions(sdkLibraries: const [], packages: ['type_reference']),
    ).importPath(path);
    final denied = const HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions.none()).importPath(path);
    ClassShouldBuilder target() => Heimdall.classes().that().haveTypeName('ExternalLegacyMixin').should();
    target().applyMixin('ref.CallbackMixin<ref.Token>').check(allowed).assertNoFindings();
    target().notApplyMixin('ref.CallbackMixin<Token>').check(allowed).assertNoFindings();
    target().notApplyMixin('ref.CallbackMixin<ref.Token>').check(denied).assertNoFindings();
  });
}
