import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/name_query.dart';
import 'package:heimdall_test/src/util/extension/lookup/compilation_unit_member_extension.dart';
import 'package:test/test.dart';

import 'support/memory_freeze_store.dart';

void main() {
  const root = 'test/code_fixtures/core_mapper_review/lib';
  const importer = HeimdallFileImporter(useCache: false);
  final project = importer.importPath(root);
  final first = project.fileByRelativePath('first.dart')!;
  final second = project.fileByRelativePath('second.dart')!;

  test('layer restrictions follow declarations through a barrel and ignore unused exports', () {
    final snapshot = importer.importPath('test/code_fixtures/core_mapper_review/layers');
    final report = Heimdall.layers()
        .layer('Mapper')
        .definedBy(['mapper/**'])
        .layer('Core')
        .definedBy(['core/**'])
        .whereLayer('Mapper')
        .mayOnlyAccessLayers(['Mapper'])
        .consideringOnlyDependenciesInLayers()
        .asRule()
        .check(snapshot);

    expect(
      report.findings.map((finding) => finding.filePath),
      unorderedEquals([
        snapshot.fileByRelativePath('mapper/direct.dart')!.absolutePath,
        snapshot.fileByRelativePath('mapper/indirect.dart')!.absolutePath,
      ]),
    );
  });

  test('generic constructors match field formals by position and name before inferring types', () {
    final snapshot = importer.importPath('test/code_fixtures/core_mapper_review/bindings');
    final report = Heimdall.code().publicSignaturesShouldNotUseDynamic().check(snapshot);

    expect(
      report.findings.map((finding) => finding.message),
      unorderedEquals([
        'dynamicFirst has public dynamic type',
        'dynamicSecond has public dynamic type',
      ]),
    );
  });

  test('prefixed aliases retain their owner across reexports, parts and cycles', () {
    const path = 'test/code_fixtures/core_mapper_review/lookup';
    final snapshot = importer.importPath(path);
    final consumer = snapshot.fileByRelativePath('consumer.dart')!;
    final origin = consumer.members.last.node;
    final product = snapshot.fileByRelativePath('product.dart')!.members.single;

    expect(snapshot.parseErrors, isEmpty);
    expect(origin.declarationModelNamed(snapshot, 'api.Alias'), same(product));
    expect(origin.declarationNamed(snapshot, 'api.Product'), same(product.node));
    expect(origin.declarationModelNamed(snapshot, 'Product'), same(consumer.members.first));
    expect(origin.declarationModelNamed(snapshot, 'api.LoopA'), isNull);
    expect(origin.declarationModelNamed(snapshot, 'api.LoopB'), isNull);
    expect(origin.canonicalTypeName('api.Alias', snapshot), 'Product');
    expect(() => origin.declarationModelNamed(importer.importPath(path), 'Product'), throwsStateError);

    final directive = consumer.importDirectives.single;
    final models = snapshot.declarationNamespace.typeModelsThrough(directive);
    expect(models.map((model) => model.name), unorderedEquals(['Alias', 'LoopA', 'Product']));
    expect(models.clear, throwsUnsupportedError);
    expect(snapshot.declarationNamespace.typesThrough(directive), orderedEquals(models.map((model) => same(model.node))));
  });

  test('a class and a reexported typedef with the same prefix remain ambiguous', () {
    final snapshot = importer.importPath('test/code_fixtures/core_mapper_review/lookup', const ReferenceImportOptions.none());
    final origin = snapshot.fileByRelativePath('ambiguous.dart')!.members.single.node;
    expect(snapshot.referenceTypes.visible(origin, 'Alias', prefix: 'api'), hasLength(2));
    Heimdall.methods().that().haveName('ambiguousResult').should().notHaveReturnType('Product').check(snapshot).assertNoFindings();
    Heimdall.classes()
        .that()
        .haveTypeName('AmbiguousConsumer')
        .should()
        .notReferenceType('Product')
        .and()
        .notDependOnClassesWithTypeName('Product')
        .check(snapshot)
        .assertNoFindings();
  });

  test('static calls and named constructors use the qualified type even with a local homonym', () {
    final snapshot = importer.importPath('test/code_fixtures/core_mapper_review/lookup');
    MemberShouldBuilder method(String name) => Heimdall.methods().that().haveName(name).should();
    method('useStatic').callStaticMethod('Product', 'build').check(snapshot).assertNoFindings();
    method('useLocal').callStaticMethod('Product', 'build').check(snapshot).assertNoFindings();
    expect(method('shadowPrefix').callStaticMethod('Product', 'build').check(snapshot).findings, hasLength(1));
    method('useConstructor').callConstructor('Alias').check(snapshot).assertNoFindings();
    expect(method('useConstructor').callStaticMethod('Alias', 'named').check(snapshot).findings, hasLength(1));
  });

  test('only hierarchy matches the target of a prefixed constructor alias through an export and a part', () {
    final snapshot = importer.importPath('test/code_fixtures/core_mapper_review/lookup', const ReferenceImportOptions.none());
    final report = Heimdall.methods()
        .that()
        .haveName('useConstructor')
        .should()
        .callConstructorWithArguments('Alias', constructorName: 'named', fromPackage: 'review')
        .and()
        .notCallConstructorWithArguments('Alias', constructorName: 'missing')
        .and()
        .notCallConstructor('Product', fromPackage: 'review')
        .and()
        .callConstructor('Product', resolution: TypeResolution.hierarchy, fromPackage: 'review')
        .and()
        .notCallConstructor('Product', resolution: TypeResolution.hierarchy, fromPackage: 'other')
        .and()
        .notCallConstructor('Product', resolution: TypeResolution.textual)
        .check(snapshot);
    expect(report.checkedCount, 1);
    report.assertNoFindings();
  });

  test('static call batches keep alternatives in request order for files and members', () {
    final snapshot = importer.importPath('test/code_fixtures/core_mapper_review/lookup');
    const names = ['named', 'missing', 'named'];
    final file = Heimdall.files().that().resideInPath('consumer.dart').should().callAnyStaticMethod('Product', names).check(snapshot);
    final member = Heimdall.methods().that().haveName('useStatic').should().callAnyStaticMethod('Product', names).check(snapshot);

    for (final finding in [file.findings.single, member.findings.single]) {
      expect(finding.alternatives.map((entry) => entry.description), names.map((name) => 'call static method Product.$name'));
      expect(finding.alternatives.map((entry) => entry.findings.single.filePath), everyElement(finding.filePath));
    }
    expect(file.findings.single.line, isNull);
    expect(member.findings.single.line, snapshot.members.singleWhere((item) => item.name == 'useStatic').line);
  });

  test('a forbidden static call reports every occurrence including nested functions', () {
    final snapshot = importer.importPath('test/code_fixtures/core_mapper_review/lookup');
    final file = snapshot.fileByRelativePath('consumer.dart')!;
    final report = Heimdall.files().that().resideInPath('consumer.dart').should().notCallStaticMethod('Product', 'build').check(snapshot);
    final expected = RegExp(r'api\.Product\.build').allMatches(file.content).take(2).map((match) {
      final location = file.lineInfo.getLocation(match.start + 'api.Product.'.length);
      return (location.lineNumber, location.columnNumber);
    });
    expect(report.findings, hasLength(2));
    expect(report.findings.map((finding) => (finding.line, finding.column)), expected);
  });

  test('call rules isolate sibling initializers sharing a field declaration', () {
    final snapshot = importer.importPath('test/code_fixtures/member_queries');
    final fields = snapshot.members.where((member) => member.ownerName == 'Pair').toList();
    expect(fields.first.node, same(fields.last.node));

    final methods = Heimdall.fields().that().callMethod('build').should().haveName('first').check(snapshot);
    final constructors = Heimdall.fields().that().callConstructor('Product').should().haveName('second').check(snapshot);
    expect(methods.checkedCount, 1);
    expect(constructors.checkedCount, 1);
    methods.assertNoFindings();
    constructors.assertNoFindings();

    Heimdall.fields()
        .that()
        .haveName('first')
        .should()
        .callStaticMethod('Product', 'build')
        .and()
        .notCallConstructorTypeNameStartingWith('Prod', resolution: TypeResolution.direct)
        .and()
        .notCallConstructorTypeNameMatching(RegExp('Product'), resolution: TypeResolution.direct)
        .check(snapshot)
        .assertNoFindings();
    Heimdall.fields()
        .that()
        .haveName('second')
        .should()
        .notCallMethodNameEndingWith('uild')
        .and()
        .notCallMethodNameMatching(RegExp('build'))
        .and()
        .notCallStaticMethod('Product', 'build')
        .check(snapshot)
        .assertNoFindings();
  });

  test('batch conditions scan once and only build diagnostics that reach the report', () {
    var scans = 0;
    final missing = <String>[];
    final query = NameQuery<HeimdallSourceFile>(
      ['a', 'b', 'a'],
      label: (name) => 'include $name',
      scan: (file, _, requested, {required firstMatchOnly}) {
        scans++;
        return file == first ? {'b'} : {};
      },
      missing: (file, name) {
        missing.add(name);
        return HeimdallValidationInfo(filePath: file.absolutePath, message: 'missing $name');
      },
    );
    final none = query.condition(
      'include none',
      (checks, description) => HeimdallCondition.noneOf(checks, description: description),
      prohibited: true,
    );
    final any = query.anyCondition('include any', (checks, description) => HeimdallCondition.anyOf(checks, description: description));
    final all = query.condition('include all', (checks, description) => HeimdallCondition.allOf(checks, description: description));

    expect(none.check(second, project), isEmpty);
    expect(none.check(first, project).single.message, 'should not include b');
    expect(any.check(first, project), isEmpty);
    expect(missing, isEmpty);
    expect(all.check(first, project), hasLength(2));
    expect(missing, ['a', 'a']);
    missing.clear();
    expect(any.check(second, project).single.alternatives, hasLength(3));
    expect(missing, ['a', 'b', 'a']);
    expect(scans, 5);
  });

  test('field batches select each method independently and report every requested violation', () {
    final snapshot = importer.importPath('test/code_fixtures/member_queries');
    final rule = Heimdall.methods()
        .that()
        .accessAllFields(['f0', 'f127', 'f0'])
        .and()
        .accessNoFields(['f128'])
        .should()
        .accessAllFields(['f128', 'f1', 'f129', 'f128'])
        .and()
        .accessNoFields(['f127', 'f0']);

    final report = rule.check(snapshot);
    expect(report.checkedCount, 1);
    expect(report.findings.map((finding) => finding.message), [
      'Batch128.consume does not access field f128',
      'Batch128.consume does not access field f129',
      'Batch128.consume does not access field f128',
      'should not access field f127',
      'should not access field f0',
    ]);
  });

  test('generic call inference scopes nested callbacks and stays independent of query order', () {
    final snapshot = importer.importPath('test/code_fixtures/core_mapper_review/inference');
    final fields = snapshot.members.where((member) => member.owner.name == 'Values' && member.isField).toList();
    final resolver = snapshot.staticTypes;
    const expected = {'number': 'int', 'text': 'String', 'nested': 'int'};

    expect(fields.map((field) => field.name), unorderedEquals(expected.keys));
    for (final field in fields.followedBy(fields.reversed)) {
      expect(resolver.field(field)?.name, expected[field.name], reason: field.name);
    }
  });

  group('written constructors', () {
    final snapshot = importer.importPath('test/code_fixtures/core_mapper_review/constructors');
    final file = snapshot.files.single;
    ClassShouldBuilder requireType(String name) => Heimdall.classes().that().haveTypeName(name).should();

    test('constructor syntax is immutable and retains the primary and body nodes', () {
      final token = snapshot.typeDeclarations.singleWhere((type) => type.name == 'Token');
      final written = token.writtenConstructors;
      expect(written, same(token.writtenConstructors));
      expect(written.map((entry) => entry.name), ['named', 'empty', 'parse']);
      expect(written.first.node, same(token.primaryConstructor));
      expect(written.skip(1).map((entry) => entry.node), orderedEquals(token.constructors.map(same)));
      expect(token.writtenConstructorNames, {'named', 'empty', 'parse'});
      expect(token.writtenConstructorNames.clear, throwsUnsupportedError);
      expect(written.clear, throwsUnsupportedError);
      expect(file.constructorsForClass(className: 'Token'), orderedEquals(token.constructors.map(same)));
    });

    test('primary and body declarations use the same names and preserve locations in inverse rules', () {
      expect(snapshot.parseErrors, isEmpty);
      final failures = requireType('Token').notDeclareConstructor(name: 'named').check(snapshot).findings;
      expect(failures.single.line, 1);
      expect(failures.single.column, file.content.indexOf('named') + 1);
      expect(requireType('Token').notDeclareConstConstructor(name: 'named').check(snapshot).findings, hasLength(1));
      requireType('Token').declareConstructorWithNameMatching(RegExp(r'^named$')).check(snapshot).assertNoFindings();
      requireType('Token').declareAllConstructors(['named', 'empty', 'parse']).check(snapshot).assertNoFindings();
      requireType('Hidden').haveOnlyPrivateConstructors().check(snapshot).assertNoFindings();
      requireType('Implicit').notDeclareConstructor().check(snapshot).assertNoFindings();
    });

    test('file signatures reuse the original parameters in diagnostic order', () {
      final parameters = file.signatureParameters;
      final token = snapshot.typeDeclarations.singleWhere((type) => type.name == 'Token');
      expect(parameters, same(file.signatureParameters));
      expect(parameters.first, same(token.primaryConstructor!.formalParameters.parameters.single));
      expect(parameters.map((parameter) => parameter.name?.lexeme), ['rawValue', 'text', 'secret', 'label', 'title', 'title', 'title']);
      expect(parameters.clear, throwsUnsupportedError);
    });

    test('file rules include primary constructors without mixing owners or local parameters', () {
      Heimdall.files()
          .that()
          .declareConstructor(name: 'named', className: 'Token')
          .should()
          .declareConstConstructor(className: 'Hidden')
          .and()
          .declareFactoryConstructor(className: 'Token')
          .and()
          .notDeclareFactoryConstructor(className: 'Hidden')
          .and()
          .declareConstructor(className: 'Label')
          .and()
          .notDeclareConstructor(className: 'Implicit')
          .and()
          .receiveAllParameters(['rawValue', 'secret', 'label', 'text'])
          .and()
          .notReceiveParameter('localOnly')
          .check(snapshot)
          .assertNoFindings();
      final findings = Heimdall.files().should().notDeclareConstConstructor(className: 'Token').check(snapshot).findings;
      expect(findings.map((finding) => finding.line), [1, 2]);
      expect(findings.first.column, file.content.indexOf('const') + 1);
    });

    test('forwarding follows the requested method even when signatures are identical', () {
      final report = Heimdall.fields()
          .that()
          .haveName('title')
          .and()
          .passMatchingParameterToReturnedConstructorIn('rename')
          .should()
          .haveMatchingParameterInAllMethods(['rename', 'reset'])
          .and()
          .passMatchingParameterToReturnedConstructorIn('rename')
          .and()
          .notPassMatchingParameterToReturnedConstructorIn('reset')
          .check(snapshot);
      expect(report.checkedCount, 1);
      report.assertNoFindings();
    });

    test('named primary invocations are constructor calls and excluded from method calls', () {
      Heimdall.methods()
          .that()
          .haveName('create')
          .should()
          .callConstructor('Token')
          .and()
          .callConstructorWithArguments('Token', constructorName: 'named', positionalArguments: ['42'])
          .and()
          .notCallMethod('named')
          .check(snapshot)
          .assertNoFindings();
    });
  });

  test('constructor projections agree for primary, explicit and absent constructors', () {
    final snapshot = importer.importPath('test/code_fixtures/mapper_refactoring/lib');

    for (final declaration in snapshot.declarations) {
      final node = declaration.node;

      expect(declaration.constructorCount, node.constructorCount, reason: declaration.name);
      expect(declaration.constructorParameterCount, node.constructorParameterCount, reason: declaration.name);
    }

    final token = snapshot.extensionTypeDeclarations.single;
    expect(token.constructors, isEmpty);
    expect(token.constructorCount, 1);
    expect(token.constructorParameterCount, 1);
  });

  test('all selectors retain canonical identities and the per-file order of code units', () {
    final cases = [
      (Heimdall.members(), project.classMembers.expand(project.membersOf)),
      (Heimdall.fields(), project.fields.expand(project.membersOf)),
      (Heimdall.methods(), project.methods.map(project.memberOf)),
      (Heimdall.constructors(), project.constructors.map(project.memberOf)),
      (Heimdall.codeUnits(), project.codeUnits.map(project.memberOf)),
    ];

    for (final (scope, expected) in cases) {
      final seen = <HeimdallMember>[];
      final report = scope
          .should()
          .satisfy(
            HeimdallCondition('record member', (item, _) {
              seen.add(item);
              return HeimdallFindings(subject: item, passed: true);
            }),
          )
          .check(project);
      expect(report.checkedCount, expected.length);
      expect(seen, orderedEquals(expected.map(same)));
    }

    expect(project.members.where((member) => member.isField).map((member) => member.name), ['visible', '_hidden']);
    expect(Heimdall.codeUnits().should().bePublic().selector(project).map((member) => member.name), [
      'value',
      'value',
      '+',
      'run',
      'new',
      'new',
      'finish',
      'new',
    ]);
  });

  test('a continued code-unit rule keeps the custom selection and its order', () {
    final units = Heimdall.codeUnits().should().bePublic();
    final selection = units.selector(project).take(3).toList().reversed.toList();
    final custom = HeimdallRule<HeimdallMember>(
      selector: (_) => selection,
      predicate: units.predicate,
      condition: units.condition,
      continuationContext: MemberSelection.codeUnits,
    );
    final continued = custom.and().bePublic();
    expect(continued.selector(project), orderedEquals(selection.map(same)));
    expect(continued.check(project).checkedCount, selection.length);
  });

  test('name queries start from the selected declaration even when its name is ambiguous', () {
    final snapshot = importer.importPath('test/code_fixtures/core_mapper_review/hierarchy');
    final duplicates = snapshot.typeDeclarations.where((item) => item.name == 'Duplicate').toList();
    expect(duplicates, hasLength(2));
    final rule = Heimdall.classes().should().extendTypeNameMatching(RegExp(r'^Base<String>$'), resolution: TypeResolution.hierarchy);
    expect(rule.condition.check(duplicates.first, snapshot), isEmpty);
    expect(rule.condition.check(duplicates.last, snapshot), hasLength(1));
    expect(() => rule.condition.check(duplicates.first, project), throwsStateError);

    final methods = Heimdall.methods()
        .that()
        .areDeclaredInClassesThatApplyMixinTypeNameMatching(RegExp('Tagged'))
        .and()
        .areDeclaredInClassesThatImplementTypeNameStartingWith('Contr')
        .and()
        .areDeclaredInClassesAssignableToTypeNameEndingWith('Base')
        .should()
        .haveName('first')
        .check(snapshot);
    expect(methods.checkedCount, 1);
    methods.assertNoFindings();
  });

  group('canonical owners', () {
    final snapshot = importer.importPath('test/code_fixtures/core_mapper_review/owners');
    final child = snapshot.typeDeclarations.singleWhere((item) => item.name == 'Child');
    final isChild = HeimdallPredicate<HeimdallDeclaration>('are Child', (item, _) => identical(item, child));
    ClassShouldBuilder requireChild() => Heimdall.classes().that().satisfy(isChild).should();
    MemberPredicateBuilder constructor() => Heimdall.constructors().that().areDeclaredInClassesThat(isChild);

    test('field formals and super formals resolve in the same constructor', () {
      constructor()
          .and()
          .receiveParameterTypeNameAllOf(['int', 'String', 'bool'])
          .should()
          .receiveParameterAssignableTo('bool!')
          .check(snapshot)
          .assertNoFindings();
      constructor()
          .and()
          .receiveParameterTypeNameStartingWith('Str', resolution: TypeResolution.direct)
          .should()
          .receiveParameterTypeNameEndingWith('ool', resolution: TypeResolution.direct)
          .check(snapshot)
          .assertNoFindings();
      constructor()
          .and()
          .notReceiveParameterTypeName('double')
          .should()
          .receiveParameterTypeNameMatching(RegExp(r'^int$'), resolution: TypeResolution.direct)
          .check(snapshot)
          .assertNoFindings();
      requireChild().receiveParameterTypeName('bool').check(snapshot).assertNoFindings();
      Heimdall.files().should().receiveParameterTypeName('bool').check(snapshot).assertNoFindings();
      final failure = constructor().should().notReceiveParameterAssignableTo('String').check(snapshot).findings.single;
      expect(failure.message, 'Child.new must not receive parameter assignable to String');
      expect(failure.line, child.members.singleWhere((item) => item.isConstructor).line);
    });

    test('implicit overrides retain inherited arguments and fields use the right source', () {
      final method = child.members.singleWhere((item) => item.isMethod);
      expect(method.resolvedReturnTypeName(snapshot), 'String');
      Heimdall.methods().that().areDeclaredInClassesThat(isChild).should().receiveParameterTypeName('String').check(snapshot).assertNoFindings();
      final copies = snapshot.members.where((item) => item.name == 'copy');
      expect(copies.map((member) => member.resolvedFieldTypeName(snapshot)), ['int', 'String']);
      expect(copies.toList().reversed.map((member) => member.resolvedFieldTypeName(snapshot)), ['String', 'int']);
    });

    test('SDK members, record fields, indexing and calls preserve the original binding', () {
      final rule = Heimdall.code().publicSignaturesShouldNotUseDynamic();
      for (var run = 0; run < 2; run++) {
        final report = rule.check(snapshot);
        expect(
          report.findings.map((finding) => finding.message),
          unorderedEquals([
            'exposedElement has public dynamic type',
            'exposedIndex has public dynamic type',
            'exposedRecord has public dynamic type',
            'exposedCall has public dynamic type',
          ]),
        );
      }
    });

    test('type name conditions preserve distinct descriptions, diagnostics and match locations', () {
      final rule = requireChild().extendTypeNameMatching(RegExp('Parent'));
      final match = rule.condition.evaluate(child, snapshot);
      expect(match.passed, isTrue);
      expect(match.findings.single.line, child.line);
      expect(match.findings.single.message, 'Child extends a type name matching ${RegExp('Parent').displayPattern} (as written)');
      expect(
        requireChild().notImplementTypeNameStartingWith('Contr').check(snapshot).findings.single.message,
        'Child should not implement a type name starting with Contr (as written)',
      );
      expect(
        requireChild().beAssignableToTypeNameEndingWith('Missing').check(snapshot).findings.single.message,
        'Child should be assignable to a type name ending with Missing',
      );
      expect(
        requireChild().notApplyMixinTypeNameEndingWith('gged').check(snapshot).findings.single.message,
        'Child should not apply a mixin with type name ending with gged (as written)',
      );
    });

    test('shared type conditions retain their wording and source locations', () {
      for (final (rule, expected) in [
        (requireChild().notExtend('Parent<String>'), 'not extend Parent<String>'),
        (requireChild().notImplement('Contract<String>'), 'not implement Contract<String>'),
        (requireChild().notApplyMixin('Tagged'), 'not apply mixin Tagged'),
        (requireChild().notBeAssignableTo('Contract<String>'), 'not be assignable to Contract<String>'),
        (requireChild().implement('Contract<int>'), 'implement Contract<int>'),
      ]) {
        final failure = rule.check(snapshot).findings.single;
        expect(rule.condition.description, expected);
        expect(failure.message, 'Child should $expected');
        expect(failure.line, child.line);
        expect(failure.filePath, child.sourcePath);
      }
    });
  });

  test('a leading or starts with the first explicit predicate in each family', () {
    final classes = Heimdall.classes().that().or().arePrivate().should().bePrivate().check(project);
    final fields = Heimdall.fields().that().or().not().arePublic().should().bePrivate().check(project);
    final files = Heimdall.files().that().or().resideInPath('first.dart').should().exist().check(project);

    for (final report in [classes, fields, files]) {
      expect(report.checkedCount, 1);
      report.assertNoFindings();
    }

    expect(Heimdall.classes().that().should().bePublic().check(project).checkedCount, 3);
  });

  test('inverting a negated condition retains each offending import location', () {
    final positive = Heimdall.files().should().notImportUri('dart:io').check(project);
    final inverted = Heimdall.noFiles().should().not().notImportUri('dart:io').check(project);
    expect(positive.findings, hasLength(2));
    expect(
      inverted.findings.map((info) => (info.filePath, info.line, info.column)),
      orderedEquals(positive.findings.map((info) => (info.filePath, info.line, info.column))),
    );
    final alternatives = Heimdall.files().should().importUri('absent').or().beEmpty().condition;
    final detail = alternatives.not().not().check(first, project).single;
    expect(detail.alternatives, hasLength(2));
  });

  test('double inversion evaluates once and keeps the original alternatives', () {
    var calls = 0;
    final condition = Heimdall.files().should().importUri('missing').or().beEmpty().condition;
    final failure = condition.evaluate(first, project);
    final counted = HeimdallCondition<HeimdallSourceFile>('count calls', (file, snapshot) {
      calls++;
      return failure;
    });
    final recovered = counted.not().not().check(first, project).single;

    expect(calls, 1);
    expect(recovered.alternatives, orderedEquals(failure.findings.single.alternatives.map(same)));
  });

  test('freeze retains each inverted occurrence and matches the diagnostic message by default', () {
    final direct = Heimdall.files().should().notImportUri('dart:io');
    final inverted = Heimdall.noFiles().should().not().notImportUri('dart:io');
    final store = MemoryFreezeStore();
    final frozen = inverted.freeze(store: store);
    final initial = frozen.check(project);
    expect(initial.findings.map((finding) => finding.line), [1, 2]);
    frozen.check(project).assertNoFindings();
    expect(store.writes, 1);

    final changedRule = direct.freeze(store: store, updateMode: FreezeUpdateMode.readOnly);
    expect(changedRule.check(project).findings, hasLength(2));
    expect(store.writes, 1);
  });

  test('ignore patterns match the final wording after double inversion', () {
    final previous = [...HeimdallConfiguration.ignoredViolationPatterns];
    addTearDown(() {
      HeimdallConfiguration.ignoredViolationPatterns
        ..clear()
        ..addAll(previous);
    });
    final direct = Heimdall.files().should().notImportUri('dart:io');
    final inverted = Heimdall.noFiles().should().not().notImportUri('dart:io');
    HeimdallConfiguration.clearIgnoredViolationPatterns();
    HeimdallConfiguration.addIgnoredViolationPattern('imports forbidden URI dart:io');
    direct.check(project).assertNoFindings();
    expect(inverted.check(project).findings.map((finding) => finding.message), ['must not import dart:io', 'must not import dart:io']);
    HeimdallConfiguration.addIgnoredViolationPattern('must not import dart:io');
    inverted.check(project).assertNoFindings();
  });

  test('invalid escapes yield findings and do not abort either URI policy', () {
    final source = project.fileByRelativePath('malformed.dart')!;
    expect(source.sourceUris, hasLength(3));

    for (final occurrence in source.sourceUris) {
      expect(occurrence.isValid, isFalse);
      expect(project.resolveDirective(occurrence.directive).branches.single.kind, DirectiveBranchKind.invalid);
    }

    for (final rule in [Heimdall.code().preferRelativeUris(), Heimdall.code().preferPackageUris()]) {
      final report = rule.check(project);
      expect(report.checkedCount, project.files.length);
      expect(report.findings.where((info) => info.filePath == source.absolutePath).map((info) => info.line), [1, 2, 3]);
    }

    expect(ReferenceImportOptions(packages: ['other']).allows('package:other/bad%FF.dart'), isFalse);
    expect(() => ReferenceImportOptions(packageLibraries: ['package:other/bad%FF.dart']), throwsArgumentError);
  });

  test('unit lookup validates ownership even across imports of the same path', () {
    final node = first.members.first.node;
    expect(project.unitOf(node), same(first));
    final other = importer.importPath(root);
    expect(() => other.unitOf(node), throwsStateError);
    expect(() => other.declarationOf(node), throwsStateError);
    expect(() => other.resolveDirective(second.importDirectives.single), throwsStateError);
  });

  test('grouped directives match file queries by identity and order, including missing parts', () {
    const partsRoot = 'test/code_fixtures/mapper_refactoring/lib';
    final complete = importer.importPath(partsRoot);
    final partial = HeimdallFileImporter(
      useCache: false,
      importOptions: [PathPredicateImportOption((path) => path.endsWith('library.dart'))],
    ).importPath(partsRoot);
    expect(complete.resolvedParts, isNotEmpty);
    expect(partial.unresolvedParts, isNotEmpty);

    for (final snapshot in [project, complete, partial]) {
      final files = snapshot.files;
      final groups = [
        (snapshot.resolvedImports, files.expand((file) => file.resolvedImports(snapshot))),
        (snapshot.unresolvedLocalImports, files.expand((file) => file.unresolvedLocalImports(snapshot))),
        (snapshot.externalImports, files.expand((file) => file.externalImports(snapshot))),
        (snapshot.resolvedExports, files.expand((file) => file.resolvedExports(snapshot))),
        (snapshot.unresolvedLocalExports, files.expand((file) => file.unresolvedLocalExports(snapshot))),
        (snapshot.externalExports, files.expand((file) => file.externalExports(snapshot))),
        (snapshot.resolvedParts, files.expand((file) => file.resolvedParts(snapshot))),
        (snapshot.unresolvedParts, files.expand((file) => file.unresolvedParts(snapshot))),
      ];

      for (final (actual, expected) in groups) {
        expect(actual, orderedEquals(expected.map(same)));
      }
    }
  });

  test('project directive subsets are immutable, stable and separate from resolution results', () {
    final conditional = second.importDirectives.single;

    for (final subset in [project.internalPackageImports, project.externalPackageImports, project.packageSrcImports]) {
      expect(subset.single, same(conditional));
    }

    expect(project.resolvedImports.single, same(conditional));
    expect(project.externalImports, contains(conditional));
    expect(project.unresolvedLocalImports, contains(conditional));
    expect(project.resolvedExports.single, same(second.exportDirectives.single));
    expect(project.unresolvedLocalExports, contains(second.exportDirectives.single));

    final projections = <List<Directive> Function()>[
      () => project.internalPackageImports,
      () => project.externalPackageImports,
      () => project.packageSrcImports,
      () => project.resolvedImports,
      () => project.unresolvedLocalImports,
      () => project.externalImports,
      () => project.resolvedExports,
      () => project.unresolvedLocalExports,
      () => project.externalExports,
      () => project.resolvedParts,
      () => project.unresolvedParts,
    ];

    for (final read in projections) {
      final result = read();
      expect(read(), same(result));
      expect(result.clear, throwsUnsupportedError);
    }

    final other = importer.importPath(root);
    expect(other.internalPackageImports.single, isNot(same(conditional)));
    expect(project.resolveDirective(conditional).branches, isNot(same(project.resolveDirective(conditional).branches)));
  });
}
