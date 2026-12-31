import 'package:heimdall_test/heimdall_test.dart';

import 'package:test/test.dart';

abstract final class _RegexPatterns {
  static final implementationIgnore = RegExp(r'//\s*ignore(?:_for_file)?:[^\n]*\bimplementation_imports\b');
  static final dartFileName = RegExp(r'^[a-z][a-z0-9_]*\.dart$');
  static final camelCaseBoundary = RegExp('([a-z0-9])([A-Z])');
  static final acronymBoundary = RegExp('([A-Z]+)([A-Z][a-z])');
  static final pascalCase = RegExp(r'^[A-Z][A-Za-z0-9]*$');
  static final upperCaseLetter = RegExp('[A-Z]');
  static final mapperProcessingImport = RegExp('^package:heimdall_test/src/mapper/(processor|importer)/');
}

void main() {
  group('Heimdall self architecture', () {
    late final HeimdallProject project;

    setUpAll(() {
      HeimdallFileImporter.clearCache();
      project = const HeimdallFileImporter(useCache: false).importPath();
    });

    test('imports its own package library surface', () {
      expect(project.packageName, 'heimdall_test');
      expect(project.files, isNotEmpty);
      expect(
        project.files.map((file) => file.relativePath),
        everyElement(endsWith('.dart')),
      );

      expect(project.fileByRelativePath('heimdall_test.dart'), isNotNull);
      expect(
        project.typeDeclarations.map((declaration) => declaration.name),
        containsAll([
          'HeimdallFileImporter',
          'Heimdall',
          'HeimdallProject',
          'HeimdallRule',
        ]),
      );
    });

    test(
      'keeps all package sources parseable and free of forbidden directives',
      () {
        Heimdall.code().shouldParse().check(project).assertNoFindings();
        Heimdall.code().shouldNotImportDartMirrors().check(project).assertNoFindings();
        Heimdall.code().shouldNotUsePartOf().check(project).assertNoFindings();
        Heimdall.code().shouldNotImportPackage('heimdall').check(project).assertNoFindings();
      },
    );

    test('keeps public barrels exporting only package library entrypoints', () {
      Heimdall.code()
          .barrelFilesShouldOnlyExport(
            barrelPattern: '*.dart',
            allowedExportPatterns: [
              'heimdall.dart',
              'src/*.dart',
              'src/features/*_features/export.dart',
            ],
          )
          .check(project)
          .assertNoFindings();
    });

    test('keeps rule queries in utilities and source collection inside the mapper', () {
      const processingPaths = {
        'src/util/analysis/flow_promotion_index.dart',
        'src/util/analysis/reference_type_lookup.dart',
        'src/mapper/processor/member_relationship_index.dart',
        'src/mapper/processor/reference_source_reader.dart',
        'src/mapper/processor/returned_constructor_parameter_index.dart',
      };
      for (final path in processingPaths) {
        expect(project.fileByRelativePath(path), isNotNull);
        expect(project.fileByRelativePath('src/mapper/model/${path.split('/').last}'), isNull);
      }
      expect(project.fileByRelativePath('src/mapper/model/reference_library.dart'), isNotNull);
      expect(project.fileByRelativePath('src/util/analysis/reference_source_reader.dart'), isNull);
      Heimdall.files()
          .that()
          .resideInPath('src/features/**')
          .should()
          .notImportUriMatching(_RegexPatterns.mapperProcessingImport)
          .check(project)
          .assertNoFindings();
    });

    test('keeps exports in barrel files without imports or implementations', () {
      for (final file in project.files.where((file) => file.directives.whereType<ExportDirective>().isNotEmpty)) {
        expect(file.directives.whereType<ImportDirective>(), isEmpty, reason: file.relativePath);
        expect(file.declarations.whereType<ClassDeclaration>(), isEmpty, reason: file.relativePath);
        expect(file.declarations.whereType<ExtensionDeclaration>(), isEmpty, reason: file.relativePath);
      }
    });

    test('uses public libraries of dependencies without suppressing implementation imports', () {
      for (final file in project.files) {
        expect(file.file.content, isNot(matches(_RegexPatterns.implementationIgnore)), reason: file.relativePath);
        for (final target in file.dependencies.expand((directive) => directive.targetUris)) {
          final uri = Uri.parse(target);
          if (uri.scheme == 'package' && uri.pathSegments.first != project.packageName) {
            expect(uri.pathSegments.elementAtOrNull(1), isNot('src'), reason: '${file.relativePath} imports $target');
          }
        }
      }
    });

    test('package operations are synchronous and only log through the current zone', () {
      for (final file in project.files) {
        for (final expression in file.expressions) {
          if (expression is MethodInvocation) {
            expect(
              expression.methodName.name,
              isNot(isIn(['runZoned', 'scheduleMicrotask', 'getLibraryByUri', 'unawaited'])),
              reason: file.relativePath,
            );
          }
          if (expression is SimpleIdentifier && expression.name == 'Zone') {
            expect(expression.parent?.parent?.toSource(), startsWith('Zone.current.print('), reason: file.relativePath);
          }
          expect(expression, isNot(isA<AwaitExpression>()), reason: file.relativePath);
        }
      }
    });

    test('parses source snapshots only through the importer', () {
      final parsers = <String>[];
      for (final file in project.files) {
        for (final call in file.expressions.whereType<MethodInvocation>()) {
          final name = call.methodName.name;
          if (const {'parseString', 'parseFile', 'getParsedLibrary'}.contains(name)) {
            parsers.add('${file.relativePath} $name');
          }
        }
      }
      expect(
        parsers,
        unorderedEquals([
          'src/mapper/importer/source_file_parser.dart parseString',
        ]),
      );
    });

    test('restricts file access to import, configuration and baseline storage', () {
      const importer = 'src/mapper/importer/heimdall_file_importer.dart';
      const references = 'src/mapper/importer/reference_source_importer.dart';
      const readers = {importer, references, 'src/core/freeze/freeze_baseline_store.dart', 'src/core/heimdall_configuration.dart'};
      const ioFiles = {
        ...readers,
        'src/mapper/importer/dart_sdk_path.dart',
        'src/mapper/importer/reference_root.dart',
        'src/mapper/importer/source_file_discovery.dart',
      };
      const reads = {'readAsString', 'readAsStringSync', 'readAsBytes', 'readAsBytesSync', 'readAsLines', 'readAsLinesSync', 'openRead'};
      for (final file in project.files) {
        if (!ioFiles.contains(file.relativePath)) {
          expect(file.dependencies.expand((directive) => directive.targetUris), isNot(contains('dart:io')), reason: file.relativePath);
        }
        for (final call in file.expressions.whereType<MethodInvocation>()) {
          if (reads.contains(call.methodName.name)) {
            expect(readers, contains(file.relativePath), reason: '${file.relativePath}:${call.offset}');
          }
          if (call.methodName.name == 'ReferenceSourceRegistry') {
            expect(file.relativePath, references, reason: call.toSource());
          }
          if (const {'locate', 'resolveDartSdkPath'}.contains(call.methodName.name)) {
            expect([references, 'src/mapper/importer/dart_sdk_path.dart'], contains(file.relativePath), reason: call.toSource());
          }
        }
      }
    });

    test('keeps fixed regular expressions in static final fields', () {
      Iterable<AstNode> descendants(AstNode node) sync* {
        yield node;
        for (final child in node.childEntities.whereType<AstNode>()) {
          yield* descendants(child);
        }
      }

      for (final file in project.files) {
        for (final node in file.declarations.expand(descendants)) {
          final arguments = switch (node) {
            InstanceCreationExpression(:final constructorName, :final argumentList) when constructorName.type.name.lexeme == 'RegExp' =>
              argumentList.arguments,
            MethodInvocation(:final target, :final methodName, :final argumentList) when target == null && methodName.name == 'RegExp' =>
              argumentList.arguments,
            _ => null,
          };
          final pattern = arguments?.firstOrNull?.argumentExpression;
          if (pattern is! StringLiteral || pattern.stringValue == null) {
            continue;
          }
          final variable = node.parent;
          final field = variable?.parent?.parent;
          final reason = '${file.relativePath}:${node.offset} must declare its fixed regex in a static final field';
          expect(variable, isA<VariableDeclaration>(), reason: reason);
          expect(field, isA<FieldDeclaration>(), reason: reason);
          final declaration = field! as FieldDeclaration;
          expect(declaration.isStatic && declaration.fields.isFinal, isTrue, reason: reason);
        }
      }
    });

    test('keeps built-in sight classes final', () {
      Heimdall.classes()
          .that()
          .resideInPath('src/library/**')
          .and()
          .haveTypeNameStartingWith('Heimdall')
          .and()
          .satisfy(HeimdallPredicate('are class declarations', (item, project) => item.node is ClassDeclaration))
          .should()
          .beFinal()
          .check(project)
          .assertNoFindings();
    });

    test('keeps built-in rule APIs free of meaningless wrappers', () {
      Heimdall.classes().that().resideInPath('src/library/**').should().satisfy(_notHaveMeaninglessRuleWrappers()).check(project).assertNoFindings();
    });

    test('keeps source file and type names conventional', () {
      Heimdall.files().that().resideInPath('src/**').should().haveNameMatching(_RegexPatterns.dartFileName).check(project).assertNoFindings();

      Heimdall.classes().that().resideInPath('src/**').should().satisfy(_havePascalCasePublicTypeNames()).check(project).assertNoFindings();
    });

    test('keeps utility files named after their single extension receiver', () {
      final files = project.files.where((file) => file.relativePath.startsWith('src/util/extension/'));
      expect(files, isNotEmpty);
      for (final file in files) {
        final extensions = file.declarations.whereType<ExtensionDeclaration>().toList();
        expect(extensions, hasLength(1), reason: file.relativePath);
        final receiver = extensions.single.onClause?.extendedType;
        expect(receiver, isA<NamedType>(), reason: file.relativePath);
        final typeName = (receiver! as NamedType).name.lexeme;
        final baseName = typeName
            .replaceAllMapped(_RegexPatterns.camelCaseBoundary, (match) => '${match[1]}_${match[2]}')
            .replaceAllMapped(_RegexPatterns.acronymBoundary, (match) => '${match[1]}_${match[2]}')
            .toLowerCase();
        expect(file.relativePath.split('/').last, '${baseName}_extension.dart', reason: file.relativePath);
      }
    });

    test('keeps core rule files named after their public rule class', () {
      const rulePaths = [
        'src/core/class_rules/**',
        'src/core/file_rules/**',
        'src/core/member_rules/**',
      ];

      for (final path in rulePaths) {
        Heimdall.files()
            .that()
            .resideInPath(path)
            .and()
            .resideOutsideOfPath('src/core/heimdall_builder_contracts.dart')
            .and()
            .resideOutsideOfPath('src/core/**/features/**')
            .and()
            .resideOutsideOfPath('src/core/member_rules/member_rules.dart')
            .should()
            .haveAtMostOnePublicClass()
            .check(project)
            .assertNoFindings();

        Heimdall.files()
            .that()
            .resideInPath(path)
            .and()
            .resideOutsideOfPath('src/core/heimdall_builder_contracts.dart')
            .and()
            .resideOutsideOfPath('src/core/**/features/**')
            .and()
            .resideOutsideOfPath('src/core/member_rules/member_rules.dart')
            .should()
            .havePublicClassNameMatchingFileName()
            .check(project)
            .assertNoFindings();
      }
    });

    test('every rule with a package filter has a non-nullable resolution and a documented default', () {
      var checked = 0;
      for (final member in project.members) {
        if (!member.owner.relativePath.startsWith('src/features/') || !member.owner.isExtension || member.name.startsWith('_')) {
          continue;
        }
        final package = member.parameters.where((parameter) => parameter.name?.lexeme == 'fromPackage').singleOrNull;
        final resolution = member.parameters.where((parameter) => parameter.name?.lexeme == 'resolution').singleOrNull;
        if (package == null && resolution == null) {
          continue;
        }
        final rule = '${member.ownerName}.${member.name}';
        checked++;
        expect(package?.type?.toSource(), 'String?', reason: rule);
        expect(resolution?.type?.toSource(), 'TypeResolution', reason: rule);
        final pattern = const ['StartingWith', 'EndingWith', 'Matching'].any(member.name.contains);
        final expected = member.name.contains('Assignable')
            ? TypeResolution.hierarchy
            : pattern
            ? TypeResolution.textual
            : TypeResolution.direct;
        expect(resolution?.defaultClause?.value.toSource(), expected.toString(), reason: rule);
      }
      expect(checked, greaterThan(0));
    });

    test('keeps each enum in its own utility file', () {
      expect(project.enumDeclarations, isNotEmpty);
      for (final declaration in project.enumDeclarations) {
        final baseName = declaration.name
            .replaceAllMapped(_RegexPatterns.camelCaseBoundary, (match) => '${match[1]}_${match[2]}')
            .replaceAllMapped(_RegexPatterns.acronymBoundary, (match) => '${match[1]}_${match[2]}')
            .toLowerCase();
        expect(declaration.relativePath, 'src/util/enum/$baseName.dart');
        expect(declaration.unit.members.single, same(declaration));
      }
    });

    test('features and library rules use mapper models without accessing importer or processor internals', () {
      _mapperBoundaries().check(project).assertNoFindings();
    });

    test('mapper restrictions follow the used symbol through the same facade', () {
      const root = 'test/code_fixtures/core_mapper_review/mapper_boundaries';
      final fixture = const HeimdallFileImporter(useCache: false).importPath(root);
      final report = _mapperBoundaries().check(fixture);

      expect(fixture.parseErrors, isEmpty);
      expect(
        report.findings.map((finding) => finding.filePath),
        unorderedEquals([
          fixture.fileByRelativePath('src/features/processor_use.dart')!.absolutePath,
          fixture.fileByRelativePath('src/library/importer_use.dart')!.absolutePath,
        ]),
      );
    });

    test('keeps source layers depending in the documented direction', () {
      Heimdall.layers()
          .layer('Public')
          .definedBy(['*.dart'])
          .layer('Core')
          .definedBy([
            'src/core.dart',
            'src/core/(**)',
          ])
          .layer('Mapper')
          .definedBy(['src/mapper/(**)'])
          .layer('Features')
          .definedBy(['src/features/(**)'])
          .layer('Util')
          .definedBy(['src/util/(**)'])
          .layer('Dsl')
          .definedBy(['src/heimdall.dart'])
          .layer('Library')
          .definedBy(['src/library_rules.dart', 'src/library/(**)'])
          .layer('Plugins')
          .definedBy(['src/plugins.dart'])
          .whereLayer('Public')
          .mayOnlyAccessLayers(['Core', 'Mapper', 'Dsl', 'Library', 'Plugins', 'Features'])
          .whereLayer('Mapper')
          .mayOnlyAccessLayers(['Mapper', 'Util'])
          .whereLayer('Core')
          .mayOnlyAccessLayers(['Core', 'Mapper', 'Util'])
          .whereLayer('Features')
          .mayOnlyAccessLayers(['Core', 'Mapper', 'Dsl', 'Features', 'Util'])
          .whereLayer('Util')
          .mayOnlyAccessLayers(['Core', 'Mapper', 'Util'])
          .whereLayer('Dsl')
          .mayOnlyAccessLayers(['Core', 'Mapper', 'Dsl', 'Library', 'Features', 'Util'])
          .whereLayer('Library')
          .mayOnlyAccessLayers(['Core', 'Mapper', 'Dsl', 'Library', 'Features', 'Util'])
          .whereLayer('Plugins')
          .mayOnlyAccessLayers(['Core', 'Mapper'])
          .asRule()
          .as('Heimdall source layers')
          .check(project)
          .assertNoFindings();
    });
  });
}

/// Restricts only dependencies on mapper implementation details.
/// The full layer rule checks the remaining directions separately.
HeimdallRule<HeimdallProject> _mapperBoundaries() {
  return Heimdall.layers()
      .layer('Rules')
      .definedBy([
        'src/features/(**)',
        'src/library/(**)',
        'src/library_rules.dart',
      ])
      .layer('Mapper models')
      .definedBy(['src/mapper/model/(**)'])
      .layer('Mapper internals')
      .definedBy([
        'src/mapper/importer/(**)',
        'src/mapper/processor/(**)',
      ])
      .whereLayer('Rules')
      .mayOnlyAccessLayers(['Rules', 'Mapper models'])
      .consideringOnlyDependenciesInLayers()
      .asRule();
}

HeimdallCondition<HeimdallDeclaration> _havePascalCasePublicTypeNames() {
  return HeimdallCondition('have PascalCase public type names', (
    declaration,
    project,
  ) {
    final findings = !declaration.isPublic || _RegexPatterns.pascalCase.hasMatch(declaration.name)
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: declaration.sourcePath,
              line: declaration.line,
              message: '${declaration.name} should use PascalCase',
            ),
          ];
    return HeimdallFindings(
      subject: declaration,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallDeclaration> _notHaveMeaninglessRuleWrappers() {
  return HeimdallCondition('not have meaningless rule wrappers', (
    declaration,
    project,
  ) {
    final findings = <HeimdallValidationInfo>[];
    for (final method in declaration.syntaxMembers.whereType<MethodDeclaration>()) {
      final wrappedRuleName = _singleReturnedLocalMethodName(method);
      if (wrappedRuleName == null) {
        continue;
      }

      findings.add(
        HeimdallValidationInfo(
          filePath: declaration.sourcePath,
          line: method.line,
          message: '${declaration.name}.${method.name.lexeme} only wraps $wrappedRuleName',
        ),
      );
    }
    return HeimdallFindings(
      subject: declaration,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

String? _singleReturnedLocalMethodName(MethodDeclaration method) {
  final body = method.body;
  if (body is! BlockFunctionBody) {
    return null;
  }

  final statements = body.block.statements.where((statement) => statement is! EmptyStatement).toList();
  if (statements.length != 1) {
    return null;
  }

  final statement = statements.single;
  if (statement is! ReturnStatement) {
    return null;
  }

  final expression = statement.expression;
  if (expression is! MethodInvocation) {
    return null;
  }
  if (expression.target != null) {
    return null;
  }

  final wrappedRuleName = expression.methodName.name;
  if (wrappedRuleName == method.name.lexeme) {
    return null;
  }
  if (wrappedRuleName.startsWith(_RegexPatterns.upperCaseLetter)) {
    return null;
  }
  return wrappedRuleName;
}
