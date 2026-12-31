import 'package:analyzer/dart/analysis/features.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:package_config/package_config_types.dart';
import 'package:path/path.dart' as p;
import 'package:pub_semver/pub_semver.dart';

/// Builds package identities from the configuration supplied at import time.
final class ExternalPackageCollector {
  /// Does not discover paths or open files.
  const ExternalPackageCollector();

  /// Retains only the namespaces requested by the owning project.
  Map<String, HeimdallPackage> collect(HeimdallProject project, PackageConfig? config, String? sdk) {
    final options = project.referenceOptions;
    final names = {
      ...options.packages,
      for (final uri in options.packageLibraries) Uri.parse(uri).pathSegments.first,
    };
    final packages = <String, HeimdallPackage>{};
    if (config != null) {
      for (final package in config.packages) {
        if (!names.contains(package.name) || package.root.scheme != 'file' || package.packageUriRoot.scheme != 'file') {
          continue;
        }
        final root = p.normalize(package.root.toFilePath());
        final language = package.languageVersion;
        final version = language == null ? null : Version(language.major, language.minor, 0);
        packages[package.name] = HeimdallPackage.reference(
          rootPath: root,
          name: package.name,
          origin: HeimdallPackageOrigin.external,
          featureSet: version == null
              ? FeatureSet.latestLanguageVersion()
              : FeatureSet.fromEnableFlags2(sdkLanguageVersion: version, flags: const []),
          languageVersion: version?.toString(),
          referenceOptions: project.referenceOptions,
          project: project,
        );
      }
    }
    if (sdk != null) {
      for (final uri in options.sdkLibraries) {
        packages[uri] = HeimdallPackage.reference(
          rootPath: sdk,
          name: uri,
          origin: HeimdallPackageOrigin.dartSdk,
          featureSet: FeatureSet.latestLanguageVersion(),
          referenceOptions: project.referenceOptions,
          project: project,
        );
      }
    }
    return packages;
  }
}
