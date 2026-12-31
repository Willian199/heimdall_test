import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

abstract final class _RegexPatterns {
  static final auditContract = RegExp(r'^AuditContract$');
  static final missing = RegExp('Missing');
  static final product = RegExp('Product');
}

void main() {
  const importer = HeimdallFileImporter(useCache: false);
  const fixture = 'test/bug_audit_fixtures';
  final hierarchy = importer.importPath(fixture);
  final relationships = hierarchy;

  group('bug audit: mixin interface inheritance', () {
    for (final className in ['DirectMixinWorker', 'ChildMixinWorker']) {
      test('$className inherits the interface without declaring implements', () {
        final report = Heimdall.classes()
            .that()
            .haveTypeName(className)
            .should()
            .beAssignableTo('AuditContract')
            .and()
            .beAssignableToTypeNameEndingWith('Contract')
            .and()
            .beAssignableToTypeNameStartingWith('Audit')
            .and()
            .beAssignableToTypeNameMatching(_RegexPatterns.auditContract)
            .and()
            .notImplement('AuditContract', resolution: TypeResolution.hierarchy)
            .and()
            .notImplementTypeNameStartingWith('Audit')
            .and()
            .notImplementTypeNameEndingWith('Contract')
            .and()
            .notImplementTypeNameMatching(_RegexPatterns.auditContract)
            .check(hierarchy);

        expect(report.checkedCount, 1);
        report.assertNoFindings();
      });

      test('$className fails negative assignability conditions', () {
        ClassShouldBuilder subject() => Heimdall.classes().that().haveTypeName(className).should();
        for (final rule in [
          subject().notBeAssignableTo('AuditContract'),
          subject().notBeAssignableToTypeNameStartingWith('Audit'),
          subject().notBeAssignableToTypeNameEndingWith('Contract'),
        ]) {
          final report = rule.check(hierarchy);
          expect(report.checkedCount, 1);
          expect(report.findings, hasLength(1));
        }
      });
    }

    test('list selectors and conditions reach the interface through a mixin', () {
      final report = Heimdall.classes()
          .that()
          .haveTypeNameEndingWith('MixinWorker')
          .and()
          .areAssignableTo('AuditContract')
          .and()
          .areAssignableToTypeNameStartingWithAnyOf(['Audit', 'Missing'])
          .and()
          .areAssignableToTypeNameMatchingAnyOf([_RegexPatterns.auditContract, _RegexPatterns.missing])
          .should()
          .beAssignableToAnyOf(['MissingContract', 'AuditContract'])
          .and()
          .beAssignableToAllOf(['AuditContract', 'AuditContractMixin'])
          .and()
          .beAssignableToTypeNameStartingWithAnyOf(['Missing', 'Audit'])
          .and()
          .beAssignableToTypeNameEndingWithAnyOf(['Missing', 'Contract'])
          .and()
          .beAssignableToTypeNameMatchingAnyOf([_RegexPatterns.missing, _RegexPatterns.auditContract])
          .check(hierarchy);

      expect(report.checkedCount, 5);
      report.assertNoFindings();
    });

    test('negative assignability excludes the mixin user and retains unrelated classes', () {
      final report = Heimdall.classes()
          .that()
          .haveTypeNameEqualToAnyOf(['DirectMixinWorker', 'Product'])
          .and()
          .areNotAssignableTo('AuditContract')
          .should()
          .haveTypeName('Product')
          .check(hierarchy);

      expect(report.checkedCount, 1);
      report.assertNoFindings();
    });

    test('class aliases are omitted from the project type declaration collections', () {
      final alias = hierarchy
          .fileByRelativePath('lib/hierarchy_cases.dart')!
          .declarations
          .firstWhere((declaration) => declaration.toSource().contains('class AliasMixinWorker'));

      expect(alias.isTypeDeclaration, isTrue);
      expect(hierarchy.typeDeclarations.map((declaration) => declaration.node), contains(alias));
      expect(hierarchy.classDeclarations.map((declaration) => declaration.node), contains(alias));
    });

    test('public class aliases are omitted from public type declarations', () {
      final alias = hierarchy
          .fileByRelativePath('lib/hierarchy_cases.dart')!
          .declarations
          .firstWhere((declaration) => declaration.toSource().contains('class AliasMixinWorker'));

      expect(alias.isPublic, isTrue);
      expect(hierarchy.publicTypeDeclarations.map((declaration) => declaration.node), contains(alias));
    });

    test('class DSL cannot select a public class alias', () {
      final report = Heimdall.classes().that().haveTypeName('AliasMixinWorker').should().bePublic().allowEmpty().check(hierarchy);

      expect(report.checkedCount, 1);
    });

    test('enum interface inherited from a mixin is missed', () {
      final report = Heimdall.classes().that().haveTypeName('EnumMixinWorker').should().beAssignableTo('AuditContract').check(hierarchy);

      expect(report.findings, isEmpty);
    });
  });

  group('bug audit: returned list analysis', () {
    for (final (className, fieldName, methodName) in [
      ('ConditionalListField', 'value', 'props'),
      ('LoopListField', 'value', 'props'),
      ('BranchListFields', 'first', 'props'),
      ('BranchListFields', 'second', 'props'),
      ('ConditionalListShapes', 'nestedIf', 'nested'),
      ('ConditionalListShapes', 'conditionalBranch', 'branchAndAlways'),
      ('ConditionalListShapes', 'loopOnly', 'loopAndAlways'),
      ('ConditionalListShapes', 'loopConditional', 'loopAndConditional'),
    ]) {
      test('$className.$fieldName is treated as present in every returned list', () {
        final report = Heimdall.fields()
            .that()
            .haveName(fieldName)
            .and()
            .areDeclaredInClassesThat(
              HeimdallPredicate('are $className', (item, _) => item.name == className),
            )
            .should()
            .notBeIncludedInEveryReturnedListOf(methodName)
            .check(relationships);

        expect(report.checkedCount, 1);
        expect(report.findings, isEmpty);
      });
    }
  });

  group('unannotated top-level functions', () {
    // signature_closures.dart has the same names but different return types.
    final report = Heimdall.code().publicSignaturesShouldNotUseDynamic(pathPattern: 'lib/signature_cases.dart').check(hierarchy);
    const names = [
      'keyCount',
      'valueCount',
      'keyIsEmpty',
      'valueIsEmpty',
      'keyListLength',
      'valueListLength',
      'keyIsNotEmpty',
      'valueIsNotEmpty',
      'keyJoined',
      'valueJoined',
      'keyAny',
      'valueAny',
      'keyIteratorCanMove',
      'valueIteratorCanMove',
      'keyContains',
      'valueContains',
      'keyLengthPlus',
      'valueLengthPlus',
      'keyLengthComparison',
      'entry',
      'itemsAsList',
      'itemsFiltered',
      'itemsMapped',
      'itemsAsSet',
      'itemsSkipped',
      'itemsTaken',
      'itemsFirstWhere',
      'itemsLastWhere',
      'itemsSingleWhere',
      'itemsElementAt',
      'itemsRemoveAt',
      'itemsRemoveLast',
      'itemsExpanded',
      'itemsFollowedBy',
      'itemsGetRange',
      'itemsSublist',
      'itemsReversed',
      'itemsSkipWhile',
      'itemsTakeWhile',
      'itemsCast',
      'mapRemove',
      'mapPutIfAbsent',
      'mapCast',
      'mapUpdate',
    ];

    test('all functions are checked once in their own file', () {
      expect(names.toSet(), hasLength(44));
      expect(report.checkedCount, names.length);
      expect(report.findings, hasLength(names.length));
    });

    for (final name in names) {
      test('$name has an implicit dynamic return type', () {
        expect(report.findings.where((finding) => finding.message == '$name has public dynamic return type'), hasLength(1));
      });
    }
  });

  test('barrel rule rejects a normal Dart export with its default allowed pattern', () {
    final report = Heimdall.code().barrelFilesShouldOnlyExport(barrelPattern: 'lib/barrel/index.dart').check(hierarchy);

    expect(report.findings, isEmpty);
  });

  test('barrel default pattern rejects an allowed sibling export target', () {
    final report = Heimdall.code().barrelFilesShouldOnlyExport(barrelPattern: 'lib/barrel/other.dart').check(hierarchy);

    expect(report.findings, isEmpty);
  });

  test('barrel default pattern rejects a normal nested export target', () {
    final report = Heimdall.code().barrelFilesShouldOnlyExport(barrelPattern: 'lib/barrel/feature/index.dart').check(hierarchy);

    expect(report.findings, isEmpty);
  });

  test('pattern variable in an if-case guard is mistaken for a field read', () {
    final report = Heimdall.methods().that().haveName('readPatternGuard').should().notAccessField('value').check(hierarchy);

    expect(report.findings, isEmpty);
  });

  test('pattern variable in an if-element guard is mistaken for a field read', () {
    final report = Heimdall.methods().that().haveName('readPatternGuardInElement').should().notAccessField('value').check(hierarchy);

    expect(report.findings, isEmpty);
  });

  test('unqualified method invocation is mistaken for a constructor call', () {
    final report = Heimdall.methods().that().haveName('invokeMethod').should().notCallConstructor('Product').check(hierarchy);

    expect(report.findings, isEmpty);
  });

  test('notCallConstructor accepts a method whose parameter default creates that constructor', () {
    final report = Heimdall.methods().that().haveName('create').should().notCallConstructor('ProducedValue').check(hierarchy);

    expect(report.findings, hasLength(1));
  });

  test('notCallConstructor accepts a constructor whose parameter default creates that constructor', () {
    final report = Heimdall.constructors()
        .that()
        .haveName('new')
        .and()
        .areDeclaredInClassesThat(
          HeimdallPredicate('are DefaultConstructorParameter', (declaration, _) => declaration.name == 'DefaultConstructorParameter'),
        )
        .should()
        .notCallConstructor('ProducedValue')
        .check(hierarchy);

    expect(report.findings, hasLength(1));
  });

  test('notCallConstructorWithArguments accepts a method whose default contains matching arguments', () {
    final report = Heimdall.methods()
        .that()
        .haveName('create')
        .should()
        .notCallConstructorWithArguments('ProducedValue', positionalArguments: ['1'])
        .check(hierarchy);

    expect(report.findings, hasLength(1));
  });

  test('notCallConstructorWithArguments accepts a constructor whose default contains matching arguments', () {
    final report = Heimdall.constructors()
        .that()
        .haveName('new')
        .and()
        .areDeclaredInClassesThat(
          HeimdallPredicate('are DefaultConstructorParameter', (declaration, _) => declaration.name == 'DefaultConstructorParameter'),
        )
        .should()
        .notCallConstructorWithArguments('ProducedValue', positionalArguments: ['1'])
        .check(hierarchy);

    expect(report.findings, hasLength(1));
  });

  test('negated constructor prefix rule accepts an unqualified matching method call', () {
    final report = Heimdall.methods()
        .that()
        .haveName('invokeMethod')
        .should()
        .notCallConstructorTypeNameStartingWith('Prod', resolution: TypeResolution.direct)
        .check(hierarchy);

    expect(report.findings, isEmpty);
  });

  test('negated constructor suffix rule accepts an unqualified matching method call', () {
    final report = Heimdall.methods()
        .that()
        .haveName('invokeMethod')
        .should()
        .notCallConstructorTypeNameEndingWith('duct', resolution: TypeResolution.direct)
        .check(hierarchy);

    expect(report.findings, isEmpty);
  });

  test('negated constructor pattern rule accepts an unqualified matching method call', () {
    final report = Heimdall.methods()
        .that()
        .haveName('invokeMethod')
        .should()
        .notCallConstructorTypeNameMatching(_RegexPatterns.product, resolution: TypeResolution.direct)
        .check(hierarchy);

    expect(report.findings, isEmpty);
  });

  group('bug audit: conditional directive branches', () {
    final file = hierarchy.fileByRelativePath('lib/uri_cases.dart')!;

    test('missing secondary import branch is not classified as unresolved local', () {
      final conditional = file.importDirectives.firstWhere(
        (directive) => directive.targetUris.contains('missing_secondary_import.dart'),
      );

      expect(hierarchy.resolveDirective(conditional).targetFiles, isNotEmpty);
      expect(file.unresolvedLocalImports(hierarchy), contains(conditional));
    });

    test('missing secondary export branch is not classified as unresolved local', () {
      final conditional = file.exportDirectives.firstWhere(
        (directive) => directive.targetUris.contains('missing_secondary_export.dart'),
      );

      expect(hierarchy.resolveDirective(conditional).targetFiles, isNotEmpty);
      expect(file.unresolvedLocalExports(hierarchy), contains(conditional));
    });

    test('out-of-scope secondary import branch is hidden by resolved primary branch', () {
      final conditional = file.importDirectives.firstWhere(
        (directive) => directive.targetUris.contains('../outside_branch.dart'),
      );

      expect(hierarchy.resolveDirective(conditional).targetFiles, isNotEmpty);
      expect(file.resolvedImports(hierarchy), contains(conditional));
      expect(file.externalImports(hierarchy), contains(conditional));
    });

    test('internal conditional package branch hides external package branch', () {
      final conditional = file.importDirectives.firstWhere(
        (directive) => directive.targetUris.contains('package:external/widgets.dart'),
      );

      expect(conditional.targetUris, contains('package:heimdall_test/test/bug_audit_fixtures/lib/present_branch.dart'));
      expect(hierarchy.internalPackageImports, contains(conditional));
      expect(hierarchy.externalPackageImports, contains(conditional));
    });

    test('unsupported mailto directive URI is rejected', () {
      final uri = file.sourceUris.firstWhere((reference) => reference.target.startsWith('mailto:'));
      expect(uri.isValid, isFalse);
    });

    for (final unsupportedUri in ['custom:resource', 'data:text/plain,hello', 'urn:example:item']) {
      test('unsupported $unsupportedUri directive URI is rejected', () {
        final uri = file.sourceUris.firstWhere((reference) => reference.target == unsupportedUri);
        expect(uri.isValid, isFalse);
      });
    }

    test('upward relative import finding names only the safe primary branch', () {
      final report = Heimdall.dependencies().noFilesShouldDependOnUpperDirectories().check(hierarchy);
      final finding = report.findings.firstWhere((finding) => finding.filePath?.endsWith('uri_cases.dart') ?? false);

      expect(finding.message, contains('../outside_branch.dart'));
    });
  });

  test('pathShouldBeEmpty passes when the selected path contains no files', () {
    final report = Heimdall.code().pathShouldBeEmpty('lib/does_not_exist').check(hierarchy);
    expect(report.findings, isEmpty);
  });

  test('pathShouldBeEmpty passes when the path pattern has no matching candidates', () {
    final report = Heimdall.code().pathShouldBeEmpty('lib/never-created/**').check(hierarchy);
    expect(report.findings, isEmpty);
  });

  test('pathShouldBeEmpty passes when no source file exists in the requested directory', () {
    final report = Heimdall.code().pathShouldBeEmpty('lib/empty-directory').check(hierarchy);
    expect(report.findings, isEmpty);
  });

  test('ignored empty-selection finding is hidden from report but still throws on assertion', () {
    final wasFailOnEmpty = HeimdallConfiguration.failOnEmptySelection;
    final previousPatterns = [...HeimdallConfiguration.ignoredViolationPatterns];
    try {
      HeimdallConfiguration.failOnEmptySelection = true;
      HeimdallConfiguration.clearIgnoredViolationPatterns();
      HeimdallConfiguration.addIgnoredViolationPattern(r'Rule \.that\(\) predicate matched no items');

      final report = Heimdall.classes().that().haveTypeName('MissingAuditType').should().bePublic().check(hierarchy);

      expect(report.hasFindings, isFalse);
      expect(report.assertNoFindings, returnsNormally);
    } finally {
      HeimdallConfiguration.failOnEmptySelection = wasFailOnEmpty;
      HeimdallConfiguration.clearIgnoredViolationPatterns();
      HeimdallConfiguration.ignoredViolationPatterns.addAll(previousPatterns);
    }
  });
}
