import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

import 'code_fixtures/mapper_refactoring/optimizations/consumer.dart' as native_optimized;
import 'code_fixtures/mapper_refactoring/references/api.dart' as native_api;
import 'code_fixtures/mapper_refactoring/references/generic.dart' as native_generic;
import 'code_fixtures/mapper_refactoring/references/implementation.dart' as native_impl;
import 'code_fixtures/mapper_refactoring/references/prefixed_api.dart' as native_prefixed;
import 'code_fixtures/mapper_refactoring/references/types.dart' as native_types;

void main() {
  const root = 'test/code_fixtures/mapper_refactoring';
  final project = const HeimdallFileImporter(useCache: false).importPath('$root/lib');
  final source = project.fileByRelativePath('library.dart')!;

  test('physical files, source syntax and canonical children form a complete immutable graph', () {
    expect(project.parseErrors, isEmpty);
    expect(project.validationFiles, hasLength(3));
    expect(source, isA<HeimdallSourceFile>());
    expect(source.file, isA<HeimdallFile>());
    expect(source.file.compilationUnit, same(source));
    expect(source.package.files, contains(source.file));
    expect(source.package.origin, HeimdallPackageOrigin.local);
    expect(source.file.lineInfo.lineStarts.clear, throwsUnsupportedError);
    expect(project.validationFiles.clear, throwsUnsupportedError);
    expect(source.package.files.clear, throwsUnsupportedError);
    expect(source.members.clear, throwsUnsupportedError);
    for (final declaration in source.members) {
      expect(declaration, isA<HeimdallDeclaration>());
      expect(declaration.unit, same(source));
      expect(project.declarationOf(declaration.node), same(declaration));
      for (final member in declaration.members) {
        expect(member.owner, same(declaration));
        expect(project.memberOf(member.node, variable: member.variable), same(member));
      }
    }
    final sample = source.members.singleWhere((declaration) => declaration.name == 'Sample');
    final fields = sample.members.where((member) => member.isField && const {'first', 'second'}.contains(member.name)).toList();
    expect(fields.map((member) => member.name), ['first', 'second']);
    expect(fields.first.node, same(fields.last.node));
    expect(fields.first, isNot(same(fields.last)));
    final extension = source.members.singleWhere((declaration) => declaration.name == 'SampleValues');
    final extensionType = source.members.singleWhere((declaration) => declaration.name == 'Token');
    expect(extension.members.map((member) => member.name), contains('total'));
    expect(extensionType.members.map((member) => member.name), contains('doubled'));
    final copyMethod = sample.members.singleWhere((member) => member.name == 'copyWith');
    expect(copyMethod.returnAnalysis, same(copyMethod.returnAnalysis));
    expect(copyMethod.forwardedConstructorFieldNames, {'first', 'second'});
    expect(copyMethod.returnAnalysis.forwardedConstructorFields.clear, throwsUnsupportedError);
    expect(sample.declarationReferences, same(sample.declarationReferences));
    expect(sample.declarationReferences.clear, throwsUnsupportedError);
  });

  test('one-time assembly links cannot replace published ownership', () {
    final declaration = source.members.first;
    final members = declaration.members;
    expect(() => source.file.attachUnit(source), throwsA(isA<Error>()));
    expect(() => source.attachProject(project), throwsA(isA<Error>()));
    expect(() => source.package.attachProject(project), throwsA(isA<Error>()));
    expect(source.file.compilationUnit, same(source));
    expect(declaration.members, same(members));
    expect(source.members, contains(declaration));
  });

  test('member metadata is immutable, reused and specific to its source snapshot', () {
    const importer = HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions.none());
    final snapshot = importer.importPath('$root/member_metadata');
    final owner = snapshot.declarations.singleWhere((declaration) => declaration.name == 'MemberMetadata');
    final method = owner.members.singleWhere((member) => member.name == 'call');
    final first = owner.members.singleWhere((member) => member.name == 'first');
    final second = owner.members.singleWhere((member) => member.name == 'second');

    expect(snapshot.parseErrors, isEmpty);
    expect(method.type, 'List<T>?');
    expect(method.parameters.map((parameter) => parameter.name?.lexeme), ['positional', 'requiredName', 'optional']);
    expect(method.parameterNames, {'positional', 'requiredName', 'optional'});
    expect(method.annotations, ['Tag']);
    expect(method.annotationNodes.single, same(method.node.metadata.single));
    expect(method.location, same(method.location));
    expect(method.parameters, same(method.parameters));
    expect(method.parameterNames, same(method.parameterNames));
    expect(method.annotations, same(method.annotations));
    expect(method.annotationNodes, same(method.annotationNodes));
    expect(method.parameters.clear, throwsUnsupportedError);
    expect(method.parameterNames.clear, throwsUnsupportedError);
    expect(method.annotations.clear, throwsUnsupportedError);
    expect(method.annotationNodes.clear, throwsUnsupportedError);

    expect(first.node, same(second.node));
    expect(first.type, method.type);
    expect(first.annotations, ['Tag']);
    expect(first.parameters, isEmpty);
    expect(first.location, owner.unit.lineInfo.getLocation(first.variable!.name.offset));
    expect(second.location, owner.unit.lineInfo.getLocation(second.variable!.name.offset));
    expect(first.location, isNot(equals(second.location)));
    expect(first.location, same(first.location));
    expect(second.location, same(second.location));

    final other = importer.importPath('$root/member_metadata').members.singleWhere((member) => member.name == 'call');
    expect(other.parameters, isNot(same(method.parameters)));
    expect(other.annotationNodes, isNot(same(method.annotationNodes)));
    expect(other.location, isNot(same(method.location)));
  });

  test('boolean parameter queries stop before consuming later parameters', () {
    final snapshot = const HeimdallFileImporter(useCache: false).importPath('$root/member_metadata');
    final method = snapshot.members.singleWhere((member) => member.name == 'call');

    Iterable<FormalParameter> parameters() sync* {
      yield method.parameters.first;

      throw StateError('A matching parameter must end the search.');
    }

    expect(
      ParameterTypeProcessor.hasParameterOfType(parameters(), 'int', snapshot, strictNullability: false),
      isTrue,
    );
  });

  test('local library parts share origin while declarations keep their physical source', () {
    final part = project.fileByRelativePath('part.dart')!;
    final declaration = part.members.single;
    expect(source.partUnits, [part]);
    expect(part.libraryUnits, containsAll([source, part]));
    expect(part.libraryUri, source.uri);
    expect(declaration.unit, same(part));
    expect(project.declarations.where((item) => identical(item.node, declaration.node)), hasLength(1));
    expect(source.partUnits.clear, throwsUnsupportedError);
    expect(part.libraryUnits.clear, throwsUnsupportedError);
  });

  test('declaration metadata reuses syntax projections and preserves canonical children', () {
    const importer = HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions.none());
    final snapshot = importer.importPath('$root/member_metadata');
    final owner = snapshot.declarations.singleWhere((declaration) => declaration.name == 'MemberMetadata');
    // Read syntax projections before canonical children to exercise lazy order.
    final fields = owner.fields;
    final constructors = owner.constructors;
    expect(owner.annotations, ['Tag']);
    expect(owner.annotationNodes.single, same(owner.node.metadata.single));
    expect(owner.location, owner.unit.lineInfo.getLocation(owner.node.codeOffset));
    expect(owner.constructorCount, 2);
    expect(owner.constructorParameterCount, 2);
    expect(owner.syntaxMembers, orderedEquals([...constructors, ...fields, ...owner.methods]));
    expect(owner.syntaxMembers, hasLength(4));
    expect(owner.members, hasLength(5));
    expect(owner.fieldVariables.map((variable) => variable.name.lexeme), ['first', 'second']);
    expect(owner.methods.single.name.lexeme, 'call');
    for (final member in owner.members) {
      expect(owner.syntaxMembers, contains(same(member.node)));
      expect(member.owner, same(owner));
    }
    expect(owner.location, same(owner.location));
    expect(owner.annotationNodes, same(owner.annotationNodes));
    expect(owner.annotations, same(owner.annotations));
    expect(owner.syntaxMembers, same(owner.syntaxMembers));
    expect(owner.constructors, same(constructors));
    expect(owner.methods, same(owner.methods));
    expect(owner.fields, same(fields));
    expect(owner.fieldVariables, same(owner.fieldVariables));
    expect(owner.annotationNodes.clear, throwsUnsupportedError);
    expect(owner.annotations.clear, throwsUnsupportedError);
    expect(owner.syntaxMembers.clear, throwsUnsupportedError);
    expect(owner.constructors.clear, throwsUnsupportedError);
    expect(owner.methods.clear, throwsUnsupportedError);
    expect(owner.fields.clear, throwsUnsupportedError);
    expect(owner.fieldVariables.clear, throwsUnsupportedError);

    final other = importer.importPath('$root/member_metadata').declarations.singleWhere((declaration) => declaration.name == owner.name);
    // Canonical children may also be requested before the syntax projections.
    expect(other.members, hasLength(5));
    expect(other.syntaxMembers, isNot(same(owner.syntaxMembers)));
    expect(other.fields.single, same(other.members.firstWhere((member) => member.isField).node));
    expect(other.annotationNodes, isNot(same(owner.annotationNodes)));
    expect(other.location, isNot(same(owner.location)));
  });

  test('declaration projections preserve empty bodies and extension-type primary constructors', () {
    final token = source.members.singleWhere((declaration) => declaration.name == 'Token');
    expect(token.constructors, isEmpty);
    expect(token.constructorCount, 1);
    expect(token.constructorParameterCount, 1);
    expect(token.methods.single.name.lexeme, 'doubled');
    expect(token.fields, isEmpty);
    final extension = source.members.singleWhere((declaration) => declaration.name == 'SampleValues');
    expect(extension.constructorCount, 0);
    expect(extension.constructorParameterCount, 0);
    expect(extension.methods.single.name.lexeme, 'total');

    final snapshot = const HeimdallFileImporter(useCache: false).importPath('$root/member_metadata');
    for (final name in ['metadataFunction', 'MetadataCallback']) {
      final declaration = snapshot.declarations.singleWhere((item) => item.name == name);
      expect(declaration.syntaxMembers, isEmpty);
      expect(declaration.members, isEmpty);
      expect(declaration.constructors, isEmpty);
      expect(declaration.constructorCount, 0);
      expect(declaration.constructorParameterCount, 0);
      expect(declaration.methods, isEmpty);
      expect(declaration.fields, isEmpty);
      expect(declaration.fieldVariables, isEmpty);
    }
    expect(snapshot.declarations.singleWhere((item) => item.name == 'metadataFunction').annotations, ['Tag']);
  });

  test('source syntax projections are reused without retaining directive query results', () {
    expect(source.directives, same(source.directives));
    expect(source.declarations, same(source.declarations));
    expect(source.importDirectives, same(source.importDirectives));
    expect(source.typeDeclarations, same(source.typeDeclarations));
    expect(source.classMembers, same(source.classMembers));
    expect(source.methods, same(source.methods));
    expect(source.fields, same(source.fields));
    expect(source.declarations, orderedEquals(source.members.map((declaration) => declaration.node)));
    expect(source.directives, orderedEquals(source.unit.directives));
    expect(source.typeDeclarations.map((node) => node.name), ['Sample', 'SampleValues', 'Token']);
    expect(source.methods.map((node) => node.name.lexeme), ['props', 'copyWith', 'total', 'doubled']);
    final sample = source.members.singleWhere((declaration) => declaration.name == 'Sample');
    expect(source.fields, orderedEquals(sample.fields));
    for (final member in sample.members) {
      expect(source.classMembers, contains(same(member.node)));
    }
    for (final collection in <List<Object>>[
      source.directives,
      source.declarations,
      source.importDirectives,
      source.typeDeclarations,
      source.classMembers,
      source.methods,
      source.fields,
    ]) {
      expect(collection.clear, throwsUnsupportedError);
    }
    final first = source.resolvedImports(project);
    final second = source.resolvedImports(project);
    expect(second, orderedEquals(first));
    expect(second, isNot(same(first)));
    expect(project.staticTypes, isNot(same(project.staticTypes)));
    final other = const HeimdallFileImporter(useCache: false).importPath('$root/lib').fileByRelativePath('library.dart')!;
    expect(other.directives, isNot(same(source.directives)));
    expect(other.methods, isNot(same(source.methods)));
  });

  test('member expressions preserve source order, identity and executable boundaries', () {
    const importer = HeimdallFileImporter(useCache: false, referenceOptions: ReferenceImportOptions.none());

    for (final path in ['$root/lib', '$root/member_metadata', 'test/code_fixtures/executable_syntax']) {
      final snapshot = importer.importPath(path);
      expect(snapshot.parseErrors, isEmpty);

      for (final member in snapshot.members) {
        final expressions = member.executableExpressions;
        final expected = member.owner.expressions.where(
          (expression) => member.executableRoots.any((root) => root.containsNode(expression)),
        );

        expect(expressions, orderedEquals(expected), reason: '${member.owner.name}.${member.name}');
        expect(expressions, same(member.executableExpressions));
        expect(expressions.clear, throwsUnsupportedError);
      }
    }
  });

  test('library syntax names remain local and independent of lazy access order', () {
    final snapshot = const HeimdallFileImporter(useCache: false).importPath('$root/lib');
    final library = snapshot.fileByRelativePath('library.dart')!;
    final part = snapshot.fileByRelativePath('part.dart')!;
    // Initialize the part before its owner to guard against lazy reentry.
    final names = part.libraryNames;
    expect(names, unorderedEquals(['Sample', 'SampleValues', 'Token', 'FromPart']));
    expect(names, isNot(contains('Dependency')));
    expect(library.libraryNames, equals(names));
    expect(part.libraryNames, same(names));
    expect(library.libraryNames, same(library.libraryNames));
    expect(part.libraryTypeNames, same(part.libraryTypeNames));
    expect(part.libraryValueNames, same(part.libraryValueNames));
    expect(part.libraryUri, same(library.uri));
    expect(names.clear, throwsUnsupportedError);
    expect(part.libraryTypeNames.clear, throwsUnsupportedError);
    expect(part.libraryValueNames.clear, throwsUnsupportedError);
    expect(part.hasLibraryType('Sample'), isTrue);
    expect(part.hasLibraryType('FromPart'), isTrue);
    expect(part.hasLibraryType('Dependency'), isFalse);
    expect(part.hasLibraryType('Missing'), isFalse);
    expect(part.libraryTypesNamed('Sample'), orderedEquals(library.libraryTypesNamed('Sample')!));
    expect(part.libraryTypesNamed('Sample'), isNot(same(part.libraryTypesNamed('Sample'))));
  });

  test('project subsets preserve declaration order and the original canonical models', () {
    expect(project.declarations.map((declaration) => declaration.name), ['Dependency', 'Sample', 'SampleValues', 'Token', 'FromPart']);
    expect(project.classDeclarations.map((declaration) => declaration.name), ['Dependency', 'Sample', 'FromPart']);
    expect(project.extensionDeclarations.map((declaration) => declaration.name), ['SampleValues']);
    expect(project.extensionTypeDeclarations.map((declaration) => declaration.name), ['Token']);
    for (final subset in [
      project.publicDeclarations,
      project.typeDeclarations,
      project.classDeclarations,
      project.publicTypeDeclarations,
      project.publicClassDeclarations,
      project.extensionDeclarations,
      project.extensionTypeDeclarations,
    ]) {
      for (final declaration in subset) {
        expect(declaration, same(project.declarationOf(declaration.node)));
      }
      expect(subset.clear, throwsUnsupportedError);
    }
    expect(project.classDeclarations, same(project.classDeclarations));
    final metadata = const HeimdallFileImporter(useCache: false).importPath('$root/member_metadata');
    expect(metadata.topLevelFunctions.single.name, 'metadataFunction');
    expect(metadata.typeAliases.single.name, 'MetadataCallback');
    expect(metadata.annotatedDeclarations.map((declaration) => declaration.name), ['MemberMetadata', 'metadataFunction']);
    expect(metadata.annotatedTypeDeclarations.single.name, 'MemberMetadata');
    expect(metadata.annotatedDeclarations.first, same(metadata.annotatedTypeDeclarations.single));
  });

  test('directive resolution retains every branch and never proves file existence from a path', () {
    final directive = source.importDirectives.single;
    final first = project.resolveDirective(directive);
    final second = project.resolveDirective(directive);
    final dependency = project.fileByRelativePath('dependency.dart')!;
    expect(first.branches.map((branch) => branch.kind), [
      DirectiveBranchKind.importedLocal,
      DirectiveBranchKind.importedLocal,
      DirectiveBranchKind.outsideSnapshot,
      DirectiveBranchKind.invalid,
    ]);
    expect(first.branches.map((branch) => branch.uri), ['dependency.dart', 'dependency.dart', 'missing.dart', 'bad%FF.dart']);
    expect(first.branches[0].branch, isNot(same(first.branches[1].branch)));
    expect(first.targetFiles, [dependency]);
    expect(first.resolvedTargets, hasLength(2));
    expect(first.branches[2].path, isNotNull);
    expect(first.branches[2].file, isNull);
    expect(second.branches, orderedEquals(first.branches));
    expect(second.branches, isNot(same(first.branches)));
    expect(second.targetFile, same(dependency));
    expect(first.branches.clear, throwsUnsupportedError);
    final part = project.fileByRelativePath('part.dart')!;
    final named = project.resolveDirective(part.partOfDirectives.single).branches.single;
    expect(named.kind, DirectiveBranchKind.namedPartOf);
    expect(named.libraryName, 'mapper_refactoring_fixture');
    expect(named.uri, isNull);
    expect(named.path, isNull);
  });

  test('syntax errors retain their recovered AST and immutable parser diagnostics', () {
    final invalid = const HeimdallFileImporter(useCache: false).importPath('$root/invalid');
    final source = invalid.files.single;
    expect(source.unit, isA<CompilationUnit>());
    expect(source.parseErrors, isNotEmpty);
    expect(source.parseErrors.every((error) => error.line > 0 && error.column > 0), isTrue);
    expect(source.parseErrors.clear, throwsUnsupportedError);
    expect(Heimdall.files().should().haveNoParseErrors().check(invalid).findings, isNotEmpty);
  });

  test('mapper and utilities use independent libraries and methods with no top-level functions', () {
    final violations = <String>[];
    for (final directory in ['mapper', 'util']) {
      final sources = const HeimdallFileImporter(useCache: false).importPath('lib/src/$directory');
      for (final file in sources.files) {
        final unit = file.unit;
        if (unit.declarations.whereType<FunctionDeclaration>().isNotEmpty) {
          violations.add('top-level function: $directory/${file.relativePath}');
        }
        if (unit.directives.any((directive) => directive is PartDirective || directive is PartOfDirective)) {
          violations.add('part library: $directory/${file.relativePath}');
        }
        if (directory == 'mapper' && unit.declarations.whereType<ExtensionDeclaration>().isNotEmpty) {
          violations.add('extension outside util: $directory/${file.relativePath}');
        }
      }
    }
    expect(violations, isEmpty);
  });

  test('features and architecture rules do not import mapper processors or import helpers', () {
    final violations = <String>[];
    for (final directory in ['features', 'library']) {
      final sources = const HeimdallFileImporter(useCache: false).importPath('lib/src/$directory');
      for (final file in sources.files) {
        for (final directive in file.importDirectives) {
          final uri = directive.uri.stringValue ?? '';
          if (uri.contains('/mapper/processor/') || uri.contains('/mapper/importer/')) {
            violations.add('$directory/${file.relativePath}: $uri');
          }
        }
      }
    }
    expect(violations, isEmpty);
  });

  group('declaration reference regressions', () {
    final references = const HeimdallFileImporter(
      useCache: false,
      referenceOptions: ReferenceImportOptions.none(),
    ).importPath('$root/references');

    test('the compiler accepts redirecting factories and qualified generic homonyms', () {
      expect(native_api.Product(), isA<native_impl.Implementation>());
      expect(native_api.NamedProduct<String>.named('value'), isA<native_impl.GenericImplementation<String>>());
      expect(native_prefixed.PrefixedProduct<int>(42), isA<native_impl.PrefixedImplementation<int>>());
      final value = native_types.T();
      final generic = native_generic.Generic<int>()..field = value;
      expect(generic.field, same(value));
      expect(native_generic.MethodGeneric().echo<int>(value), same(value));
    });

    for (final scenario in [
      (owner: 'Product', target: 'Implementation', prefix: null),
      (owner: 'NamedProduct', target: 'GenericImplementation', prefix: null),
      (owner: 'PrefixedProduct', target: 'PrefixedImplementation', prefix: 'impl'),
    ]) {
      test('redirecting factory ${scenario.owner} depends on its implementation', () {
        expect(references.parseErrors, isEmpty);
        final declaration = references.declarations.singleWhere((item) => item.name == scenario.owner);
        final target = references.declarations.singleWhere((item) => item.name == scenario.target);
        final dependencies = DeclarationDependencyProcessor.declarationDependenciesFrom(declaration, references);
        expect(dependencies.map((dependency) => dependency.target), [same(target)]);
        expect(
          declaration.declarationReferences,
          contains(
            predicate<DeclarationReferenceOccurrence>(
              (occurrence) => occurrence.name == scenario.target && occurrence.prefix == scenario.prefix && !occurrence.shadowed,
            ),
          ),
        );
        final targetPredicate = HeimdallPredicate<HeimdallDeclaration>('are ${scenario.target}', (item, _) => item.name == scenario.target);
        final selected = Heimdall.classes().that().haveTypeName(scenario.owner);
        selected.should().dependOnClassesThat(targetPredicate).check(references).assertNoFindings();
        expect(selected.should().notDependOnClassesThat(targetPredicate).check(references).findings, hasLength(1));
      });
    }

    for (final name in ['Generic', 'MethodGeneric']) {
      test('a type parameter does not shadow a qualified type in $name', () {
        final declaration = references.declarations.singleWhere((item) => item.name == name);
        final target = references.declarations.singleWhere((item) => item.name == 'T');
        final occurrences = declaration.declarationReferences.where((occurrence) => occurrence.name == 'T' && occurrence.prefix == 'p');
        expect(occurrences, isNotEmpty);
        expect(occurrences.every((occurrence) => !occurrence.shadowed), isTrue);
        expect(DeclarationDependencyProcessor.declarationDependenciesFrom(declaration, references).single.target, same(target));
        Heimdall.classes()
            .that()
            .haveTypeName(name)
            .should()
            .dependOnClassesThat(
              HeimdallPredicate('are external T', (item, _) => item.name == 'T'),
            )
            .check(references)
            .assertNoFindings();
      });
    }

    test('an unqualified type parameter still shadows an imported homonym', () {
      final declaration = references.declarations.singleWhere((item) => item.name == 'LocalGeneric');
      final occurrences = declaration.declarationReferences.where((occurrence) => occurrence.name == 'T');
      expect(occurrences, isNotEmpty);
      expect(occurrences.every((occurrence) => occurrence.prefix == null && occurrence.shadowed), isTrue);
      expect(DeclarationDependencyProcessor.declarationDependenciesFrom(declaration, references), isEmpty);
    });

    for (final scenario in [
      (source: 'api.dart', target: 'implementation.dart', findings: 2),
      (source: 'prefixed_api.dart', target: 'implementation.dart', findings: 1),
      (source: 'generic.dart', target: 'types.dart', findings: 2),
      (source: 'local_generic.dart', target: 'types.dart', findings: 0),
    ]) {
      test('layer rules report the correct dependencies from ${scenario.source}', () {
        final report = Heimdall.layers()
            .layer('Source')
            .definedBy([scenario.source])
            .layer('Target')
            .definedBy([scenario.target])
            .whereLayer('Source')
            .mayNotAccessAnyLayer()
            .consideringOnlyDependenciesInLayers()
            .asRule()
            .check(references);
        expect(report.findings, hasLength(scenario.findings));
      });
    }
  });

  group('mapper processing optimizations', () {
    final snapshot = const HeimdallFileImporter(
      useCache: false,
      referenceOptions: ReferenceImportOptions.none(),
    ).importPath('$root/optimizations');
    final consumer = snapshot.fileByRelativePath('consumer.dart')!;

    test('a combined dependency query preserves type-first order, branches and canonical owners', () {
      expect(snapshot.parseErrors, isEmpty);
      final declaration = consumer.members.singleWhere((item) => item.name == 'Mixed');
      final dependencies = DeclarationDependencyProcessor.allDeclarationDependenciesFrom(declaration, snapshot);
      expect(dependencies.map((dependency) => dependency.target.name), [
        'SymbolType',
        'SymbolAlias',
        'SymbolType',
        'SymbolAlias',
        'functionValue',
        'accessorValue',
        'firstValue, secondValue',
        'firstValue, secondValue',
        'functionValue',
        'accessorValue',
        'firstValue, secondValue',
        'firstValue, secondValue',
      ]);
      expect(dependencies.take(4), orderedEquals(DeclarationDependencyProcessor.declarationDependenciesFrom(declaration, snapshot)));
      for (final dependency in dependencies) {
        expect(dependency.target, same(snapshot.declarationOf(dependency.target.node)));
      }
      expect(DeclarationDependencyProcessor.allDeclarationDependenciesFrom(declaration, snapshot), orderedEquals(dependencies));
      expect(DeclarationDependencyProcessor.allDeclarationDependenciesFrom(declaration, snapshot), isNot(same(dependencies)));
      expect(dependencies.clear, throwsUnsupportedError);
    });

    test('positive dependency conditions stop after the first matching target', () {
      final declaration = consumer.members.singleWhere((item) => item.name == 'Mixed');
      expect(DeclarationDependencyProcessor.targetDeclarations(declaration, snapshot).length, greaterThan(1));
      var visits = 0;
      final target = HeimdallPredicate<HeimdallDeclaration>('match the first dependency', (_, _) {
        visits++;
        if (visits > 1) {
          throw StateError('A matching dependency must end the search.');
        }
        return true;
      });

      Heimdall.classes().that().haveTypeName('Mixed').should().dependOnClassesThat(target).check(snapshot).assertNoFindings();

      expect(visits, 1);
    });

    test('URI collection follows original directive order and excludes named part-of syntax', () {
      expect(consumer.sourceUris.map((uri) => uri.target), ['symbols.dart', 'symbols.dart', 'symbols.dart', 'piece.dart']);
      final primary = consumer.sourceUris.first;
      // Request the destination before the URI and validity to exercise lazy order.
      final destination = primary.relativeDestination;
      expect(destination, consumer.uri.resolve('symbols.dart'));
      expect(primary.uri, Uri.parse('symbols.dart'));
      expect(primary.uri, same(primary.uri));
      expect(primary.relativeDestination, same(destination));
      expect(primary.isValid, isTrue);
      expect(primary.isPart, isFalse);
      expect(consumer.sourceUris.first.directive, same(consumer.exportDirectives.single));
      expect(consumer.sourceUris[1].directive, same(consumer.importDirectives.single));
      expect(consumer.sourceUris[2].directive, same(consumer.importDirectives.single));
      final part = snapshot.fileByRelativePath('piece.dart')!;
      final partReference = consumer.sourceUris.last;
      expect(partReference.isPart, isTrue);
      expect(partReference.relativeDestination, part.uri);
      expect(partReference.relativeDestination, same(partReference.relativeDestination));
      expect(consumer.sourceUris[1].uri, equals(consumer.sourceUris[2].uri));
      expect(consumer.sourceUris[1], isNot(same(consumer.sourceUris[2])));
      expect(part.sourceUris, isEmpty);
      expect(consumer.partUnits, [same(part)]);
      expect(part.libraryUnits, contains(consumer));
      expect(consumer.sourceUris, same(consumer.sourceUris));
      expect(consumer.sourceUris.clear, throwsUnsupportedError);
    });

    test('one list traversal preserves conditional guarantees, loop shadowing and alternate returns', () {
      final owner = consumer.members.singleWhere((item) => item.name == 'ReturnedLists');
      final props = owner.members.singleWhere((member) => member.name == 'props');
      final alternate = owner.members.singleWhere((member) => member.name == 'alternate');
      expect(native_optimized.ReturnedLists().props(true, [4]), [1, 2, 2, 4, 3]);
      expect(native_optimized.Mixed().total, 6);
      expect(props.returnedListFieldNames, {'always', 'left', 'right'});
      expect(props.returnedListFieldNamesInEveryReturn, {'always', 'left'});
      expect(alternate.returnedListFieldNames, {'left', 'right'});
      expect(alternate.returnedListFieldNamesInEveryReturn, isEmpty);
      expect(props.returnAnalysis, same(props.returnAnalysis));
      expect(props.returnedListFieldNames.clear, throwsUnsupportedError);
      expect(props.returnedListFieldNamesInEveryReturn.clear, throwsUnsupportedError);
    });
  });
}
