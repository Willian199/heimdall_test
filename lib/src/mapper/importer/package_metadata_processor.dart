import 'package:analyzer/dart/analysis/features.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:pub_semver/pub_semver.dart';
import 'package:yaml/yaml.dart';

/// Interprets the manifest captured by the importer for a local package.
final class PackageMetadataProcessor {
  /// Creates a stateless parser for manifest text.
  const PackageMetadataProcessor();

  /// Derives the package name and language features from the captured YAML.
  HeimdallPackage resolve(String packageRoot, String? content, {required ReferenceImportOptions referenceOptions}) {
    final yaml = content == null ? null : loadYamlNode(content);
    final pubspec = yaml is YamlMap ? yaml : null;
    final sdkConstraint = _readSdkConstraint(pubspec);

    return HeimdallPackage.source(
      rootPath: packageRoot,
      name: _readString(pubspec?.valueForKey('name')),
      featureSet: _readFeatureSet(sdkConstraint),
      referenceOptions: referenceOptions,
      pubspecContent: content,
      languageVersion: sdkConstraint,
    );
  }

  static String? _readString(YamlNode? node) {
    if (node is! YamlScalar) {
      return null;
    }

    final value = node.value;
    return value is String ? value : null;
  }

  static String? _readSdkConstraint(YamlMap? pubspec) {
    final environment = pubspec?.valueForKey('environment');

    if (environment is! YamlMap) {
      return null;
    }

    return _readString(environment.valueForKey('sdk'));
  }

  static FeatureSet _readFeatureSet(String? sdkConstraint) {
    if (sdkConstraint == null) {
      return FeatureSet.latestLanguageVersion();
    }

    try {
      final constraint = VersionConstraint.unionOf(sdkConstraint.split('||').map(VersionConstraint.parse));
      final range = constraint is VersionUnion ? constraint.ranges.firstOrNull : constraint;

      if (range is VersionRange && range.min != null) {
        return FeatureSet.fromEnableFlags2(sdkLanguageVersion: range.min!, flags: const []);
      }
    } on FormatException {
      return FeatureSet.latestLanguageVersion();
    }

    return FeatureSet.latestLanguageVersion();
  }
}
