import 'dart:io';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

/// Built-in rules for dependency and import constraints.
///
/// These checks operate on directives or package metadata. Import-policy rules
/// do not require an imported symbol to be used. For rules about which referenced
/// declarations cross architectural boundaries, use `Heimdall.layers()`.
/// Returned rules run against an imported project and are enforced with
/// `check(project).assertNoFindings()`. File checks count imported source files;
/// [pubspecShouldNotDependOn] checks the project once.
final class HeimdallDependencySight {
  /// Creates the built-in dependency sight rule provider.
  const HeimdallDependencySight();

  /// Rejects imports whose relative URI traverses a parent directory.
  ///
  /// For example, `../domain/user.dart` and `models/../user.dart` are rejected;
  /// `models/user.dart` and `package:app/domain/user.dart` are not. The rule checks
  /// written import URIs, including conditional branches, regardless of symbol
  /// usage. It does not reject exports or parts and does not follow dependencies
  /// transitively. Findings identify the offending import's file and line.
  ///
  /// ```dart
  /// Heimdall.dependencies()
  ///     .noFilesShouldDependOnUpperDirectories()
  ///     .check(project)
  ///     .assertNoFindings();
  /// ```
  HeimdallRule<HeimdallSourceFile> noFilesShouldDependOnUpperDirectories() {
    return Heimdall.files()
        .should()
        .satisfy(
          HeimdallCondition('not depend on upper directories', (item, project) {
            final findings = item.relativeUpwardImports
                .map(
                  (dependency) => HeimdallValidationInfo(
                    filePath: item.absolutePath,
                    line: dependency.line,
                    message:
                        '${item.relativePath} imports ${dependency.targetUris.where((uri) => uri == '..' || uri.startsWith('../') || uri.contains('/../')).join(', ')}',
                  ),
                )
                .toList();
            return HeimdallFindings(
              subject: item,
              passed: findings.isEmpty,
              findings: findings,
            );
          }),
        )
        .as('no files should depend on upper directories');
  }

  /// Rejects imports of `package:<packageName>/src/...`.
  ///
  /// With `'collection'` as [packageName], an import of
  /// `package:collection/src/utils.dart` is rejected, while
  /// `package:collection/collection.dart` is permitted. Conditional import
  /// branches are checked even when unused. Exports, relative URIs and other
  /// package names are outside this rule's scope. No package sources need to be
  /// loaded to check the URI; the rule also applies if [packageName] is the
  /// current package's name.
  ///
  /// ```dart
  /// Heimdall.dependencies()
  ///     .noFilesShouldImportPackageSrc('collection')
  ///     .check(project)
  ///     .assertNoFindings();
  /// ```
  HeimdallRule<HeimdallSourceFile> noFilesShouldImportPackageSrc(
    String packageName,
  ) {
    return Heimdall.files()
        .should()
        .satisfy(
          HeimdallCondition('not import package:$packageName/src', (
            item,
            project,
          ) {
            final findings = [
              for (final dependency in item.packageImports)
                for (final uri in dependency.targetUris)
                  if (uri.startsWith('package:$packageName/src/'))
                    HeimdallValidationInfo(
                      filePath: item.absolutePath,
                      line: dependency.line,
                      message: '${item.relativePath} imports internal package source $uri',
                    ),
            ];
            return HeimdallFindings(
              subject: item,
              passed: findings.isEmpty,
              findings: findings,
            );
          }),
        )
        .as('no files should import package:$packageName/src');
  }

  /// Rejects resolved directive dependencies between different feature slices.
  ///
  /// With no [featurePattern], checks `lib/features/(*)` and
  /// `lib/src/features/(*)` relative to each file's package root, independently
  /// of the imported root. An explicit pattern uses paths relative to the
  /// imported root, such as `features/(*)` when importing `lib/`.
  ///
  /// [sharedSlices] lists captured destination names. With `['shared']`,
  /// `login -> shared` is permitted, but `shared -> login` is rejected. References
  /// within one feature and targets outside the feature patterns are ignored.
  /// Only targets resolved within the imported project participate.
  ///
  /// Checks imports, exports, parts and resolved `part of` ownership links,
  /// regardless of symbol usage.
  /// Unlike `Heimdall.slices(...).shouldNotDependOnEachOther()`, this rule does not
  /// add edges to declarations reached through a barrel outside the pattern.
  /// Findings identify the source file and directive line; `checkedCount` counts
  /// imported files, including files outside the feature patterns.
  ///
  /// ```dart
  /// Heimdall.dependencies()
  ///     .featuresShouldNotDependOnEachOther(sharedSlices: ['shared'])
  ///     .check(project)
  ///     .assertNoFindings();
  /// ```
  HeimdallRule<HeimdallSourceFile> featuresShouldNotDependOnEachOther({
    String? featurePattern,
    Iterable<String> sharedSlices = const [],
  }) {
    final featurePatterns = featurePattern == null ? const ['lib/features/(*)', 'lib/src/features/(*)'] : [featurePattern];
    final sharedSliceSet = sharedSlices.map(normalizePath).toSet();
    return HeimdallRule(
      descriptionPrefix: 'features',
      selector: (project) => project.files,
      predicate: const HeimdallPredicate('all files', _allFiles),
      condition: HeimdallCondition('not depend on each other', (
        item,
        project,
      ) {
        final findings = <HeimdallValidationInfo>[];
        String featurePath(HeimdallSourceFile file) =>
            featurePattern == null ? p.relative(file.absolutePath, from: project.packageOf(file).rootPath) : file.relativePath;
        final ownFeature = _captureFeature(featurePath(item), featurePatterns);
        if (ownFeature != null) {
          for (final dependency in item.resolvedDependencies(project)) {
            for (final targetFile in project.dependencyOf(dependency).targetFiles) {
              final targetFeature = _captureFeature(
                featurePath(targetFile),
                featurePatterns,
              );
              if (targetFeature == null || targetFeature == ownFeature || sharedSliceSet.contains(normalizePath(targetFeature))) {
                continue;
              }
              findings.add(
                HeimdallValidationInfo(
                  filePath: item.absolutePath,
                  line: dependency.line,
                  message: '${item.relativePath} in feature $ownFeature imports feature $targetFeature',
                ),
              );
            }
          }
        }
        return HeimdallFindings(
          subject: item,
          passed: findings.isEmpty,
          findings: findings,
        );
      }),
    );
  }

  /// Rejects [packageName] in the imported project's root `pubspec.yaml`.
  ///
  /// Checks `dependencies`, `dev_dependencies`, then `dependency_overrides`, and
  /// reports the first section containing the exact package name. Version
  /// constraints and dependency sources do not affect the result. Transitive
  /// dependencies in `pubspec.lock` and nested package manifests are not checked.
  ///
  /// The manifest is read when the rule runs, rather than from the imported
  /// snapshot. A missing file or a YAML document that is not a map produces no
  /// finding. Invalid YAML can throw while the rule is checked.
  ///
  /// ```dart
  /// Heimdall.dependencies()
  ///     .pubspecShouldNotDependOn('forbidden_package')
  ///     .check(project)
  ///     .assertNoFindings();
  /// ```
  HeimdallRule<HeimdallProject> pubspecShouldNotDependOn(String packageName) {
    return HeimdallRule(
      descriptionPrefix: 'pubspec',
      selector: (project) => [project],
      predicate: const HeimdallPredicate('imported project', _allProjects),
      condition: HeimdallCondition('not depend on $packageName', (item, _) {
        final findings = <HeimdallValidationInfo>[];
        final pubspec = File('${item.packageRootPath}/pubspec.yaml');
        if (pubspec.existsSync()) {
          final yaml = loadYamlNode(pubspec.readAsStringSync());
          if (yaml is YamlMap) {
            const sections = [
              'dependencies',
              'dev_dependencies',
              'dependency_overrides',
            ];
            for (final section in sections) {
              final dependencies = yaml.valueForKey(section);
              if (dependencies is! YamlMap) {
                continue;
              }
              final dependencyNode = dependencies.valueForKey(packageName);
              if (dependencyNode == null) {
                continue;
              }
              final span = dependencyNode.span;
              findings.add(
                HeimdallValidationInfo(
                  filePath: pubspec.path,
                  line: span.start.line + 1,
                  column: span.start.column + 1,
                  message: 'pubspec $section depends on forbidden $packageName',
                ),
              );
              break;
            }
          }
        }
        return HeimdallFindings(
          subject: item,
          passed: findings.isEmpty,
          findings: findings,
        );
      }),
    );
  }
}

bool _allFiles(HeimdallSourceFile _, HeimdallProject project) => true;

bool _allProjects(HeimdallProject _, HeimdallProject project) => true;

String? _captureFeature(String path, Iterable<String> featurePatterns) {
  for (final pattern in featurePatterns) {
    final feature = captureSlicePathSegment(path, pattern);
    if (feature != null) {
      return feature;
    }
  }
  return null;
}
