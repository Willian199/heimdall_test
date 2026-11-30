import 'dart:io';

import 'package:analyzer/dart/analysis/features.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:path/path.dart' as p;
import 'package:pub_semver/pub_semver.dart';
import 'package:yaml/yaml.dart';

/// Package metadata needed while importing a Dart source tree.
final class ImportPackageContext {
  /// Creates package context from already resolved metadata.
  const ImportPackageContext({
    required this.rootPath,
    required this.packageRootPath,
    required this.packageName,
    required this.featureSet,
  });

  /// Resolves package metadata for the normalized import [rootPath].
  /// Searches that directory and its ancestors for `pubspec.yaml`. If none is
  /// found, [rootPath] is the package root and the package name is null. The SDK
  /// constraint's minimum selects the parser language version; absent or invalid
  /// constraints use the latest supported version. Filesystem/YAML errors propagate.
  factory ImportPackageContext.resolve(String rootPath) {
    final packageRootPath = _findPackageRoot(rootPath) ?? rootPath;
    final pubspec = _readPubspecYaml(packageRootPath);
    return ImportPackageContext(
      rootPath: rootPath,
      packageRootPath: packageRootPath,
      packageName: _readPackageName(pubspec),
      featureSet: _readFeatureSet(pubspec),
    );
  }

  /// Normalized root path passed to the importer.
  final String rootPath;

  /// Package root path containing `pubspec.yaml`, or [rootPath] when absent.
  final String packageRootPath;

  /// Package name from `pubspec.yaml`, when available.
  final String? packageName;

  /// Analyzer language feature set selected from the package SDK constraint.
  final FeatureSet featureSet;

  /// Immutable package identity for files parsed in this context.
  HeimdallPackage get package => HeimdallPackage(rootPath: packageRootPath, name: packageName);
}

String? _readPackageName(YamlMap? pubspec) {
  final name = pubspec?.valueForKey('name');
  return name is YamlScalar && name.value is String ? name.value as String : null;
}

FeatureSet _readFeatureSet(YamlMap? pubspec) {
  final environment = pubspec?.valueForKey('environment');
  final sdkNode = environment is YamlMap ? environment.valueForKey('sdk') : null;
  final sdkConstraint = sdkNode is YamlScalar && sdkNode.value is String ? sdkNode.value as String : null;
  if (sdkConstraint == null) {
    return FeatureSet.latestLanguageVersion();
  }

  try {
    final constraint = VersionConstraint.unionOf(sdkConstraint.split('||').map(VersionConstraint.parse));
    final range = constraint is VersionUnion ? constraint.ranges.firstOrNull : constraint;
    if (range is VersionRange && range.min != null) {
      return FeatureSet.fromEnableFlags2(
        sdkLanguageVersion: range.min!,
        flags: const [],
      );
    }
  } on FormatException {
    return FeatureSet.latestLanguageVersion();
  }
  return FeatureSet.latestLanguageVersion();
}

YamlMap? _readPubspecYaml(String root) {
  final pubspec = File(p.join(root, 'pubspec.yaml'));
  if (!pubspec.existsSync()) {
    return null;
  }
  final yaml = loadYamlNode(pubspec.readAsStringSync());
  return yaml is YamlMap ? yaml : null;
}

String? _findPackageRoot(String path) {
  var current = Directory(path);
  if (FileSystemEntity.isFileSync(current.path)) {
    current = current.parent;
  }
  while (current.parent.path != current.path) {
    if (File(p.join(current.path, 'pubspec.yaml')).existsSync()) {
      return p.normalize(current.path);
    }
    current = current.parent;
  }
  if (File(p.join(current.path, 'pubspec.yaml')).existsSync()) {
    return p.normalize(current.path);
  }
  return null;
}
