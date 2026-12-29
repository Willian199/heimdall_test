import 'package:heimdall_test/heimdall_test.dart';
import 'package:test/test.dart';

void main() {
  group('Importer, cache, options, and paths', () {
    const basicProject = 'test/importer_fixtures/basic_project';
    const optionsProject = 'test/importer_fixtures/options_project';

    test('imports Dart files and declarations', () {
      final project = const HeimdallFileImporter(
        useCache: false,
      ).importPath(basicProject);

      expect(project.files, hasLength(2));
      expect(
        project.files.map((file) => file.relativePath),
        orderedEquals([
          'lib/src/data/user_repository.dart',
          'lib/src/domain/user.dart',
        ]),
      );
      expect(
        project.declarations.map((declaration) => declaration.name),
        containsAll(['User', 'UserRepository', 'createRepository']),
      );
      expect(
        project.dependencies.where(
          (dependency) => project.resolveDirective(dependency).targetFile != null,
        ),
        isNotEmpty,
      );
      expect(project.dependencies.whereType<ImportDirective>(), isNotEmpty);

      final repository = project.declarations.singleWhere(
        (declaration) => declaration.name == 'UserRepository',
      );
      final packageImport = project.dependencies.singleWhere(
        (dependency) => dependency.targetUri == 'package:sample/src/domain/user.dart',
      );

      expect(
        repository,
        isA<HeimdallDeclaration>()
            .having((declaration) => declaration.node, 'node', isA<ClassDeclaration>())
            .having(
              (declaration) => declaration.relativePath,
              'relativePath',
              'lib/src/data/user_repository.dart',
            )
            .having((declaration) => declaration.line, 'line', 6)
            .having(
              (declaration) => _classMemberNames(declaration.node as ClassDeclaration),
              'members',
              containsAll(['find', 'findPackageUser']),
            ),
      );
      expect(
        packageImport,
        isA<ImportDirective>()
            .having((dependency) => dependency.line, 'line', 2)
            .having(
              (dependency) => project.resolveDirective(dependency).targetFile?.relativePath,
              'targetFile',
              'lib/src/domain/user.dart',
            )
            .having(
              (dependency) => project.resolveDirective(dependency).originPath,
              'originPath',
              endsWith('user_repository.dart'),
            ),
      );
    });

    test('keeps imported collections and syntax views immutable', () {
      final project = const HeimdallFileImporter(
        useCache: false,
      ).importPath(basicProject);
      final file = project.files.singleWhere(
        (file) => file.relativePath.endsWith('user_repository.dart'),
      );
      final repository = project.declarations.singleWhere(
        (declaration) => declaration.name == 'UserRepository',
      );
      final method = repository.methods.first;
      final packageImport = project.dependencies.singleWhere(
        (dependency) => dependency.targetUri == 'package:sample/src/domain/user.dart',
      );

      expect(repository.syntaxMembers, orderedEquals(file.classMembers));
      expect(repository.methods, orderedEquals(file.methods));
      expect(repository.fields, orderedEquals(file.fields));
      expect(repository.annotations, repository.annotationNodes.map((annotation) => annotation.name.name));
      expect(project.memberOf(method).annotations, orderedEquals(project.memberOf(method).annotations));
      expect(() => repository.syntaxMembers.clear(), throwsUnsupportedError);
      expect(() => repository.methods.clear(), throwsUnsupportedError);
      expect(() => method.annotations.clear(), throwsUnsupportedError);
      expect(file.declarations.clear, throwsUnsupportedError);
      expect(() => file.typeDeclarations.clear(), throwsUnsupportedError);
      expect(file.directives.clear, throwsUnsupportedError);
      expect(file.dependencies.clear, throwsUnsupportedError);
      expect(file.parseErrors.clear, throwsUnsupportedError);
      expect(() => file.methods.clear(), throwsUnsupportedError);
      expect(() => file.importDirectives.clear(), throwsUnsupportedError);
      expect(() => project.declarations.clear(), throwsUnsupportedError);
      expect(() => project.typeDeclarations.clear(), throwsUnsupportedError);
      expect(() => project.methods.clear(), throwsUnsupportedError);
      expect(() => project.importDirectives.clear(), throwsUnsupportedError);
      expect(project.validationFiles.clear, throwsUnsupportedError);
      expect(
        () => project.exportedTypeDeclarationsOf(file).clear(),
        throwsUnsupportedError,
      );
      expect(repository.unit, same(file));
      expect(project.memberOf(method).owner.node, same(repository.node));
      expect(project.memberOf(method), same(project.memberOf(method)));
      expect(project.resolveDirective(packageImport).file, same(file));
      expect(project.resolveDirective(packageImport).branches, orderedEquals(project.resolveDirective(packageImport).branches));
      expect(project.resolveDirective(packageImport).targetPaths.clear, throwsUnsupportedError);
      expect(project.resolveDirective(packageImport).targetFiles.clear, throwsUnsupportedError);
      expect(project.resolveDirective(packageImport).resolvedTargets.clear, throwsUnsupportedError);
    });

    test('reuses line information from an imported fixture', () {
      final project = const HeimdallFileImporter(useCache: false).importPath(basicProject);
      final file = project.fileByRelativePath('lib/src/domain/user.dart')!;

      expect(identical(file.lineInfo, file.lineInfo), isTrue);
    });

    test('declarations resolve directly to their imported source file', () {
      final project = const HeimdallFileImporter(useCache: false).importPath(basicProject);

      for (final file in project.files) {
        for (final declaration in file.declarations) {
          expect(project.declarationOf(declaration).unit, same(file));
          expect(project.declarationOf(declaration).unit, same(project.declarationOf(declaration).unit));
          expect(declaration.location, file.lineInfo.getLocation(declaration.offset));
        }
      }
    });

    test('declaration ownership stays separate across imports of the same paths', () {
      const importer = HeimdallFileImporter(useCache: false);
      final first = importer.importPath(basicProject);
      final second = importer.importPath(basicProject);
      final firstDeclaration = first.declarations.first;
      final secondDeclaration = second.declarations.first;
      final firstFile = firstDeclaration.unit;
      final secondFile = secondDeclaration.unit;

      expect(firstFile.absolutePath, secondFile.absolutePath);
      expect(firstFile, isNot(same(secondFile)));
      expect(() => second.declarationOf(firstDeclaration.node), throwsStateError);
      expect(() => first.declarationOf(secondDeclaration.node), throwsStateError);
      expect(firstDeclaration.unit, same(firstFile));
      expect(secondDeclaration.unit, same(secondFile));
    });

    test('reuses cached imports until the cache is cleared', () {
      const importer = HeimdallFileImporter();

      HeimdallFileImporter.clearCache();
      final first = importer.importPath(basicProject);
      final second = importer.importPath(basicProject);

      expect(identical(first, second), isTrue);

      HeimdallFileImporter.clearCache();

      final third = importer.importPath(basicProject);

      expect(identical(first, third), isFalse);
      expect(third.files, hasLength(2));
    });

    test('uses separate cache entries for predicate options without keys', () {
      HeimdallFileImporter.clearCache();
      final firstPredicateImporter = HeimdallFileImporter(
        importOptions: [
          PathPredicateImportOption((path) => path.endsWith('.dart')),
        ],
      );
      final secondPredicateImporter = HeimdallFileImporter(
        importOptions: [
          PathPredicateImportOption((path) => path.endsWith('.dart')),
        ],
      );

      final firstPredicate = firstPredicateImporter.importPath(basicProject);
      final secondPredicate = secondPredicateImporter.importPath(basicProject);

      expect(identical(firstPredicate, secondPredicate), isFalse);
    });

    test('uses stable cache keys for equivalent import options', () {
      const firstImporter = HeimdallFileImporter(
        importOptions: [ExcludeTestsImportOption()],
      );
      const secondImporter = HeimdallFileImporter(
        importOptions: [ExcludeTestsImportOption()],
      );

      final first = firstImporter.importPath(basicProject);
      final second = secondImporter.importPath(basicProject);

      expect(identical(first, second), isTrue);
    });

    test('imports library files and excludes generated Dart files', () {
      final project = const HeimdallFileImporter(
        importOptions: [
          IncludeLibraryImportOption(),
          ExcludeGeneratedDartImportOption.defaults(),
        ],
        useCache: false,
      ).importPath(optionsProject);

      expect(
        project.files.map((file) => file.relativePath),
        allOf(
          everyElement(startsWith('lib/')),
          isNot(contains('lib/src/data/generated.g.dart')),
        ),
      );
    });

    test('recognizes package root when importing a subdirectory', () {
      final project = const HeimdallFileImporter(useCache: false).importPath(
        '$basicProject/lib',
      );

      expect(project.rootPath, endsWith('lib'));
      expect(
        project.packageRootPath.replaceAll(r'\', '/'),
        endsWith(basicProject),
      );
      expect(project.packageName, 'sample');
      expect(
        project.fileByRelativePath('src/data/user_repository.dart'),
        isNotNull,
      );
      expect(
        project.dependencies.where(
          (dependency) => project.resolveDirective(dependency).targetFile?.relativePath == 'src/domain/user.dart',
        ),
        isNotEmpty,
      );
    });

    test('parses pubspec YAML and uses the package language version', () {
      final quotedNameProject = const HeimdallFileImporter(useCache: false).importPath(
        basicProject,
      );
      final oldLanguageProject = const HeimdallFileImporter(useCache: false).importPath(
        'test/importer_fixtures/language_project',
      );

      expect(quotedNameProject.packageName, 'sample');
      expect(
        quotedNameProject.dependencies.where(
          (dependency) =>
              dependency.targetUri == 'package:sample/src/domain/user.dart' && quotedNameProject.resolveDirective(dependency).targetFile != null,
        ),
        isNotEmpty,
      );
      expect(oldLanguageProject.files.single.parseErrors, isNotEmpty);
    });

    test('matches ArchUnit-like capture path patterns', () {
      expect(
        PathMatcher.pathMatches(
          'lib/src/features/orders/service.dart',
          'lib/src/features/(*)/service.dart',
        ),
        isTrue,
      );
      expect(
        PathMatcher.pathMatches(
          'lib/src/features/admin/users/service.dart',
          'lib/src/features/(**)/service.dart',
        ),
        isTrue,
      );
      expect(
        PathMatcher.pathMatches('lib/src/user/service/foo.dart', '..service..'),
        isTrue,
      );
      expect(
        [
          PathMatcher.pathMatches(
            r'lib\src\features\orders\service.dart',
            'lib/src/features/(*)/service.dart',
          ),
          PathMatcher.pathMatches(
            'lib/src/features/admin/users/service.dart',
            'lib/src/features/(*)/service.dart',
          ),
          PathMatcher.pathMatches(
            'lib/src/features/admin/users/service.dart',
            'lib/src/features/(**)/service.dart',
          ),
          PathMatcher.pathMatches('lib/src/user/repository/foo.dart', '..service..'),
          PathMatcher.pathMatches('lib/src/user/service/foo.dart', 'lib/src/user/*.dart'),
          PathMatcher.pathMatches('lib/src/database/repository.dart', 'data'),
          PathMatcher.pathMatches('lib/src/data/repository.dart', 'lib/src/data'),
          PathMatcher.pathMatches('lib/src/features/user/data/repository/foo.dart', 'data/repository'),
          PathMatcher.pathMatches('lib/src/data', 'lib/src/data'),
          PathMatcher.pathMatches('lib/src/data/repository.dart', 'lib/src/data/**'),
          PathMatcher.pathMatches(
            'lib/src/features/user/data/repository/foo.dart',
            '**data/repository/**',
          ),
          PathMatcher.pathMatches(
            'lib/src/features/user/data/service/foo.dart',
            '..data/service..',
          ),
          PathMatcher.pathMatches(
            'lib/src/features/user/data/service/foo_impl.dart',
            '/data/**/*impl.dart',
          ),
          PathMatcher.pathMatches(
            'lib/src/features/user/data/foo_impl.dart',
            '/data/**/*impl.dart',
          ),
          PathMatcher.pathMatches(
            'lib/src/features/todo/view/widget/todo_widget.dart',
            'view/widget',
          ),
          PathMatcher.pathMatches(
            'lib/src/features/todo/view_model/todo_widget.dart',
            'view/widget',
          ),
        ],
        orderedEquals([
          true,
          false,
          true,
          false,
          false,
          false,
          false,
          false,
          true,
          true,
          true,
          true,
          true,
          true,
          false,
          false,
        ]),
      );
      expect(
        [
          PathMatcher.captureSlicePathSegment(
            'lib/src/features/user/domain/user.dart',
            '/features/(*)/domain/**',
          ),
          PathMatcher.captureSlicePathSegment(
            'lib/src/features/user/domain/user.dart',
            'lib/**/(*)/domain/**',
          ),
          PathMatcher.captureSlicePathSegment(
            'lib/src/features/user/domain/user.dart',
            'lib/src/features/(*)',
          ),
          PathMatcher.captureSlicePathSegment(
            'lib/src/features/user/application/user.dart',
            'lib/src/features/(*)/domain/**',
          ),
        ],
        orderedEquals(['user', 'user', 'user', null]),
      );
    });
  });
}

Iterable<String> _classMemberNames(ClassDeclaration declaration) {
  final body = declaration.body;
  if (body is! BlockClassBody) {
    return const [];
  }
  return body.members.map((member) => member.name);
}
