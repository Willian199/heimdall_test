import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/file_features/helpers/import_style_conditions.dart';

/// Creates file and public-signature rules through `Heimdall.code()`.
///
/// Each method returns a rule; call `check(project).assertNoFindings()` to enforce
/// it. File rules inspect the files retained by the importer, so excluded files
/// cannot produce findings. Path patterns are relative to the imported root:
/// with the default `lib/` import, use `domain/**`, not `lib/domain/**`.
///
/// Import rules check written directives even when their symbols are unused.
/// The `prefer...Imports` methods check import style; the `prefer...Uris` methods
/// also cover exports, parts, URI validity and package boundaries. Public
/// signature checks are provided by [HeimdallPublicDynamicSignatureRule].
///
/// Rules require a nonempty selection by default. Use `allowEmpty()` when matching
/// files are optional. [pathShouldBeEmpty] already permits an empty selection.
final class HeimdallCodeSight {
  /// Creates the built-in code sight rule provider.
  const HeimdallCodeSight();

  /// Rejects an import whose URI is exactly `dart:mirrors`.
  ///
  /// Checks every conditional import branch, whether or not the import is used.
  /// Exports and indirect access through another library are outside this check.
  ///
  /// ```dart
  /// Heimdall.code()
  ///     .shouldNotImportDartMirrors()
  ///     .check(project)
  ///     .assertNoFindings();
  /// ```
  HeimdallRule<HeimdallSourceFile> shouldNotImportDartMirrors() {
    return Heimdall.files().should().notImportUri('dart:mirrors').as('code should not import dart:mirrors');
  }

  /// Rejects imports of any library in [packageName].
  ///
  /// Pass the package name, such as `collection`, rather than a complete URI.
  /// Rejects both `package:collection/collection.dart` and
  /// `package:collection/src/utils.dart`, including conditional branches.
  /// Does not reject similarly named packages, exports or relative imports.
  /// To reject a dependency declared in `pubspec.yaml`, use
  /// [HeimdallDependencySight.pubspecShouldNotDependOn].
  HeimdallRule<HeimdallSourceFile> shouldNotImportPackage(
    String packageName,
  ) {
    final escapedPackageName = RegExp.escape(packageName);
    return Heimdall.files().should().notImportUriMatching(RegExp('^package:$escapedPackageName/')).as('code should not import package:$packageName');
  }

  /// Requires every imported file to have no recorded parse errors.
  ///
  /// Reports the parser's diagnostic message, file, line and column. This checks
  /// syntax using the importer's language context; it is not a full static
  /// analysis or compilation check. An unresolved name or invalid assignment
  /// that parses successfully does not fail this rule.
  HeimdallRule<HeimdallSourceFile> shouldParse() {
    return Heimdall.files().should().haveNoParseErrors().as('code should parse');
  }

  /// Rejects every imported file matching [pathPattern] or its descendants.
  ///
  /// For example, `legacy` rejects `legacy/model.dart` and nested files under
  /// `legacy/`. Patterns use [PathMatcher.pathMatches] relative to the imported root.
  /// Produces one finding per matching file, rather than checking declarations.
  ///
  /// No matching files is a successful result, even with the default global
  /// empty-selection policy. Existing empty directories, non-Dart files and
  /// files excluded by the importer do not make this rule fail. The filesystem
  /// is not scanned again when the rule runs.
  ///
  /// ```dart
  /// Heimdall.code()
  ///     .pathShouldBeEmpty('legacy')
  ///     .check(project)
  ///     .assertNoFindings();
  /// ```
  HeimdallRule<HeimdallSourceFile> pathShouldBeEmpty(String pathPattern) =>
      _emptyPathRule(pathPattern, description: 'path $pathPattern should be empty');

  /// Allows at most one public class per file selected by [pathPattern].
  ///
  /// Counts class declarations and named mixin applications declared in that
  /// file. Private classes, enums, mixins, extensions and other declarations do
  /// not contribute to the count. A file with no public classes passes.
  HeimdallRule<HeimdallSourceFile> shouldHaveAtMostOnePublicClassPerFile({
    String pathPattern = '**',
  }) {
    return Heimdall.files().that().resideInPath(pathPattern).should().haveAtMostOnePublicClass().as('files should have at most one public class');
  }

  /// Requires same-package imports to use relative URIs, including every
  /// conditional branch and targets excluded from the imported source set.
  ///
  /// Other package imports and SDK imports are accepted. This is a style check;
  /// use [preferRelativeUris] to also validate URI syntax and package boundaries.
  /// Only imports in files selected by [pathPattern] are checked.
  ///
  /// In package `app`, rejects `package:app/domain/user.dart` and accepts
  /// `../domain/user.dart`. Package identity comes from each file's imported
  /// metadata, including nested packages. If its package name is unavailable,
  /// this rule cannot identify same-package imports and reports none for them.
  HeimdallRule<HeimdallSourceFile> preferRelativeImports({
    String pathPattern = '**',
  }) => Heimdall.files().that().resideInPath(pathPattern).should().satisfy(_preferRelativeImports()).as('files should prefer relative imports');

  /// Rejects relative import targets, regardless of package ownership.
  ///
  /// Checks every conditional branch without requiring imported targets.
  /// Uses the same check as [FileImportStyleShouldRules.notUseRelativeImports].
  /// Other URI schemes are accepted; this does not restrict imports to
  /// `package:` and `dart:`. Use [preferPackageUris] for the complete URI policy.
  /// Only imports in files selected by [pathPattern] are checked.
  ///
  /// For example, rejects `../domain/user.dart` and accepts
  /// `package:app/domain/user.dart`. Exports and part directives are unaffected.
  HeimdallRule<HeimdallSourceFile> preferPackageImports({
    String pathPattern = '**',
  }) => Heimdall.files()
      .that()
      .resideInPath(pathPattern)
      .should()
      .satisfy(fileShouldNotUseRelativeImports(description: 'prefer package imports', message: (uri) => 'Use package import instead of $uri'))
      .as('files should prefer package imports');

  /// Requires relative same-package imports/exports and `package:` external ones.
  ///
  /// SDK URIs are accepted for imports/exports. Parts and URI-based part-ofs
  /// must be relative and stay in the same package; named part-ofs are accepted.
  /// Checks URI syntax and every conditional branch without reading files.
  /// Uses each source file's package metadata, including nested packages.
  /// [pathPattern] selects source files relative to the imported root.
  ///
  /// In package `app`, accepts `export 'models/user.dart'` and rejects
  /// `export 'package:app/models/user.dart'`. An import from another package
  /// must use `package:`, even if a relative path could reach that package.
  /// Other URI schemes and relative paths escaping the source package are
  /// rejected. Targets need not be part of the imported source set.
  ///
  /// ```dart
  /// Heimdall.code()
  ///     .preferRelativeUris(pathPattern: 'domain/**')
  ///     .check(project)
  ///     .assertNoFindings();
  /// ```
  HeimdallRule<HeimdallSourceFile> preferRelativeUris({
    String pathPattern = '**',
  }) => Heimdall.files().that().resideInPath(pathPattern).should().satisfy(_preferRelativeUris()).as('files should prefer relative URIs');

  /// Requires imports/exports to use `package:` or SDK URIs.
  ///
  /// Parts and URI-based part-ofs must remain relative within the same package;
  /// named part-ofs are accepted. Checks syntax and every conditional branch.
  /// Uses each source file's package metadata, including nested packages.
  /// Rules use imported metadata only and do not read or create files.
  /// [pathPattern] selects source files relative to the imported root.
  ///
  /// Accepts `import 'package:app/domain/user.dart'` and rejects
  /// `import 'domain/user.dart'`. A directive such as `part 'user.g.dart'` must
  /// still use a relative path. Other URI schemes, malformed URIs and relative
  /// part paths escaping the source package are rejected.
  ///
  /// ```dart
  /// Heimdall.code()
  ///     .preferPackageUris()
  ///     .check(project)
  ///     .assertNoFindings();
  /// ```
  HeimdallRule<HeimdallSourceFile> preferPackageUris({
    String pathPattern = '**',
  }) => Heimdall.files().that().resideInPath(pathPattern).should().satisfy(_preferPackageUris()).as('files should prefer package URIs');

  HeimdallCondition<HeimdallSourceFile> _preferRelativeImports() {
    return HeimdallCondition('prefer relative imports', (file, project) {
      final name = project.packageOf(file).name;
      final ownPackagePrefix = name == null ? null : 'package:$name/';
      final findings = [
        if (ownPackagePrefix != null)
          for (final directive in file.packageImports)
            for (final target in directive.targetUris)
              if (target.startsWith(ownPackagePrefix))
                HeimdallValidationInfo(
                  filePath: file.absolutePath,
                  line: directive.line,
                  message: 'Use relative import instead of $target',
                ),
      ];
      return HeimdallFindings(subject: file, passed: findings.isEmpty, findings: findings);
    });
  }

  /// Requires relative internal URIs using cached source-file metadata.
  HeimdallCondition<HeimdallSourceFile> _preferRelativeUris() {
    return HeimdallCondition('prefer relative URIs', (file, project) {
      final package = project.packageOf(file);
      final packageRootUri = Uri.directory(package.rootPath);
      final findings = <HeimdallValidationInfo>[];
      for (final reference in file.sourceUris) {
        final uri = reference.uri;
        final allowed =
            reference.isValid &&
            switch (uri!.scheme) {
              'dart' => !reference.isPart,
              'package' => !reference.isPart && package.name != null && uri.pathSegments.first != package.name,
              '' => reference.relativeDestination!.toString().startsWith(packageRootUri.toString()),
              _ => false,
            };
        if (!allowed) {
          findings.add(
            HeimdallValidationInfo(
              filePath: file.absolutePath,
              line: reference.directive.line,
              message: 'URI policy: invalid ${reference.directive.runtimeType} URI ${reference.target}',
            ),
          );
        }
      }
      return HeimdallFindings(subject: file, passed: findings.isEmpty, findings: findings);
    });
  }

  /// Requires package URIs for imports/exports while keeping parts relative.
  HeimdallCondition<HeimdallSourceFile> _preferPackageUris() {
    return HeimdallCondition('prefer package URIs', (file, project) {
      final package = project.packageOf(file);
      final packageRootUri = Uri.directory(package.rootPath);
      final findings = <HeimdallValidationInfo>[];
      for (final reference in file.sourceUris) {
        final uri = reference.uri;
        final allowed =
            reference.isValid &&
            switch (uri!.scheme) {
              'dart' => !reference.isPart,
              'package' => !reference.isPart && package.name != null,
              '' => reference.isPart && reference.relativeDestination!.toString().startsWith(packageRootUri.toString()),
              _ => false,
            };
        if (!allowed) {
          findings.add(
            HeimdallValidationInfo(
              filePath: file.absolutePath,
              line: reference.directive.line,
              message: 'URI policy: invalid ${reference.directive.runtimeType} URI ${reference.target}',
            ),
          );
        }
      }
      return HeimdallFindings(subject: file, passed: findings.isEmpty, findings: findings);
    });
  }

  /// Checks the file name when a selected file declares exactly one public class.
  ///
  /// Converts the class name to snake_case and compares it with the file's base
  /// name without `.dart`: `UserRepository` expects `user_repository.dart`, and
  /// `HTTPClient` expects `http_client.dart`. The comparison is case-sensitive
  /// and does not depend on the file's directory.
  ///
  /// | Public classes declared in the file | Result |
  /// | --- | --- |
  /// | None | Passes without a naming check |
  /// | One, with the expected file name | Passes |
  /// | One, with a different file name | Reports the expected name at the class declaration |
  /// | Two or more | Passes without a naming check |
  ///
  /// Counts classes and named mixin applications declared in that file. Private
  /// classes, enums, mixins and extensions do not contribute to the count.
  /// Imported and reexported classes are not declarations of the checked file.
  ///
  /// [pathPattern] selects source files relative to the imported root and
  /// defaults to all imported files. If no files match, the usual empty-selection
  /// policy applies; `allowEmpty()` permits that case.
  ///
  /// ```dart
  /// Heimdall.code()
  ///     .publicClassNameShouldMatchFileName(pathPattern: 'domain/**')
  ///     .check(project)
  ///     .assertNoFindings();
  /// ```
  HeimdallRule<HeimdallSourceFile> publicClassNameShouldMatchFileName({
    String pathPattern = '**',
  }) {
    return Heimdall.files()
        .that()
        .resideInPath(pathPattern)
        .should()
        .havePublicClassNameMatchingFileName()
        .as('public class name should match file name');
  }

  /// Rejects named and URI-based `part of` directives in imported files.
  ///
  /// Reports each directive at its source file and line. Does not reject a
  /// library's `part 'file.dart'` directive. If the part file was excluded by
  /// the importer, its `part of` directive is not checked.
  HeimdallRule<HeimdallSourceFile> shouldNotUsePartOf() {
    return HeimdallRule(
      descriptionPrefix: 'code',
      selector: (project) => project.files,
      predicate: const HeimdallPredicate('all files', _allFiles),
      condition: HeimdallCondition('not use part of', (item, _) {
        final findings = item.partOfDirectives
            .map(
              (directive) => HeimdallValidationInfo(
                filePath: item.absolutePath,
                line: directive.line,
                message: 'uses part of',
              ),
            )
            .toList();
        return HeimdallFindings(
          subject: item,
          passed: findings.isEmpty,
          findings: findings,
        );
      }),
    );
  }

  /// Restricts the export URIs written by files matching [barrelPattern].
  ///
  /// [barrelPattern] matches a source file's path relative to the imported root;
  /// the default `**/index.dart` selects files with that name at any depth.
  /// A literal `index.dart` instead selects only that file at the imported root.
  /// [allowedExportPatterns] instead matches each written export URI, without
  /// resolving it relative to the barrel. For example, `domain/**` permits
  /// `export 'domain/user.dart'` but not `export '../domain/user.dart'`.
  ///
  /// Checks all conditional export branches. Imports, declarations and exports
  /// of the target libraries are not inspected. A selected file without exports
  /// passes; an empty allowed list rejects every export. With no matching files,
  /// the rule fails the empty-selection check unless `allowEmpty()` is used.
  ///
  /// ```dart
  /// Heimdall.code()
  ///     .barrelFilesShouldOnlyExport(
  ///       barrelPattern: '**/index.dart',
  ///       allowedExportPatterns: ['domain/**', 'application/**'],
  ///     )
  ///     .check(project)
  ///     .assertNoFindings();
  /// ```
  HeimdallRule<HeimdallSourceFile> barrelFilesShouldOnlyExport({
    String barrelPattern = '**/index.dart',
    List<String> allowedExportPatterns = const ['**/*.dart'],
  }) {
    return HeimdallRule(
      descriptionPrefix: 'barrel files',
      selector: (project) => project.files,
      predicate: HeimdallPredicate(
        'barrel files matching $barrelPattern',
        (item, _) => PathMatcher.pathMatches(item.relativePath, barrelPattern),
      ),
      condition: HeimdallCondition('only export allowed targets', (item, _) {
        final findings = [
          for (final directive in item.exportDirectives)
            for (final target in directive.targetUris)
              if (!allowedExportPatterns.any(
                (pattern) => PathMatcher.pathMatches(target, pattern),
              ))
                HeimdallValidationInfo(
                  filePath: item.absolutePath,
                  line: directive.line,
                  message: 'exports forbidden $target',
                ),
        ];
        return HeimdallFindings(
          subject: item,
          passed: findings.isEmpty,
          findings: findings,
        );
      }),
    );
  }
}

HeimdallRule<HeimdallSourceFile> _emptyPathRule(
  String pathPattern, {
  required String description,
}) {
  final normalizedPattern = PathMatcher.normalizePath(pathPattern);
  final childPattern = normalizedPattern.endsWith('/') ? '$normalizedPattern**' : '$normalizedPattern/**';
  return HeimdallRule(
    customDescription: description,
    failOnEmptySelection: false,
    selector: (project) => project.files,
    predicate: HeimdallPredicate(
      'reside in path $pathPattern',
      (item, _) => PathMatcher.pathMatches(item.relativePath, normalizedPattern) || PathMatcher.pathMatches(item.relativePath, childPattern),
    ),
    condition: HeimdallCondition('not exist', (item, _) {
      final findings = [
        HeimdallValidationInfo(
          filePath: item.absolutePath,
          message: 'should not exist',
        ),
      ];
      return HeimdallFindings(
        subject: item,
        passed: false,
        findings: findings,
      );
    }),
  );
}

bool _allFiles(HeimdallSourceFile _, HeimdallProject project) => true;
