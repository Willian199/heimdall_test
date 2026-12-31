import 'dart:convert';
import 'dart:io';

import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/mapper/importer/reference_root.dart';
import 'package:heimdall_test/src/mapper/importer/source_file_parser.dart';
import 'package:heimdall_test/src/mapper/processor/external_package_collector.dart';
import 'package:heimdall_test/src/util/extension/uri_extension.dart';
import 'package:meta/meta.dart';
import 'package:package_config/package_config_types.dart';
import 'package:path/path.dart' as p;

/// Reads SDK and package sources for one project.
@internal
abstract final class ReferenceSourceImporter {
  /// Binds exact entries now and provides a lookup for whole packages.
  static ReferenceSourceRegistry importFor(HeimdallProject project) {
    final options = project.referenceOptions;
    final config = _readPackages(project.packageRootPath, options);
    final sdk = _sdkLocation(options);
    final packages = const ExternalPackageCollector().collect(project, config, sdk.path);
    final roots = _packageRoots(config, packages);

    List<ReferenceInput> packageInputs(String uri, {bool exact = false}) {
      final parts = Uri.parse(uri).pathSegments;
      final dependency = roots[parts.first];
      if (dependency == null) {
        return const [];
      }
      final entry = dependency.root.file(parts.skip(1), allowLinks: exact);
      return _libraryInputs(dependency.package, dependency.root, entry);
    }

    return ReferenceSourceRegistry(
      project,
      packages: packages,
      inputs: {
        if (sdk.path case final path?) ..._sdkInputs(path, options, packages),
        for (final uri in options.packageLibraries) uri: packageInputs(uri, exact: true),
      },
      resolvePackage: options.packages.isEmpty ? null : packageInputs,
      sdkError: sdk.error,
    );
  }

  static Map<String, List<ReferenceInput>> _sdkInputs(String sdk, ReferenceImportOptions options, Map<String, HeimdallPackage> packages) {
    final manifest = File(options.sdkLibrariesPath ?? p.join(sdk, 'lib', 'libraries.json'));
    if (options.sdkLibrariesPath == null && !manifest.existsSync()) {
      return const {};
    }

    final platforms = jsonDecode(manifest.readAsStringSync()) as Map<String, dynamic>;
    final root = ReferenceRoot(manifest.parent.path);
    final inputs = <String, List<ReferenceInput>>{};
    for (final uri in options.sdkLibraries) {
      final name = Uri.parse(uri).path;
      for (final platform in [platforms['vm'], platforms['vm_common'], ...platforms.values]) {
        if (platform case {'libraries': final Map<String, dynamic> libraries}) {
          if (libraries[name] case {'uri': final String path}) {
            final entry = root.sdkEntry(p.normalize(manifest.uri.resolve(path).toFilePath()));
            inputs[uri] = _libraryInputs(packages[uri]!, root, entry);
            break;
          }
        }
      }
    }
    return inputs;
  }

  static List<ReferenceInput> _libraryInputs(HeimdallPackage package, ReferenceRoot root, File? entry) {
    if (entry == null) {
      return const [];
    }
    final parsed = _parse(entry, package);
    if (parsed.unit.directives.any((directive) => directive is PartOfDirective)) {
      return const [];
    }

    final inputs = <String, ReferenceInput>{entry.path: (path: entry.path, load: () => parsed)};
    for (final directive in parsed.unit.directives.whereType<PartDirective>()) {
      final part = Uri.tryParse(directive.uri.stringValue ?? '');
      final segments = part?.sourcePathSegments;
      if (part == null || part.hasScheme || segments == null || !part.path.endsWith('.dart')) {
        continue;
      }
      final file = root.file(segments, from: entry.parent.path);
      if (file != null && !inputs.containsKey(file.path)) {
        inputs[file.path] = (path: file.path, load: () => _readPart(file, package));
      }
    }
    return inputs.values.toList();
  }

  static ParsedDartSource _parse(File file, HeimdallPackage package) =>
      const HeimdallSourceFileParser().parse(package.rootPath, file.path, file.readAsStringSync(), package: package);

  static ParsedDartSource _readPart(File file, HeimdallPackage package) {
    if (!p.equals(file.resolveSymbolicLinksSync(), file.path)) {
      throw StateError('Reference path changed after import: ${file.path}');
    }
    return _parse(file, package);
  }

  static Map<String, ({HeimdallPackage package, ReferenceRoot root})> _packageRoots(PackageConfig? config, Map<String, HeimdallPackage> packages) {
    if (config == null) {
      return const {};
    }
    final roots = <String, ({HeimdallPackage package, ReferenceRoot root})>{};
    for (final entry in packages.entries) {
      final dependency = config[entry.key];
      if (dependency == null) {
        continue;
      }
      final package = entry.value;
      final path = p.normalize(dependency.packageUriRoot.toFilePath());
      if ((p.equals(path, package.rootPath) || p.isWithin(package.rootPath, path)) && Directory(path).existsSync()) {
        roots[entry.key] = (package: package, root: ReferenceRoot(path));
      }
    }
    return Map.unmodifiable(roots);
  }

  static ({String? path, Error? error}) _sdkLocation(ReferenceImportOptions options) {
    if (options.sdkLibraries.isEmpty) {
      return (path: null, error: null);
    }
    final manifest = options.sdkLibrariesPath;
    if (manifest != null) {
      return (path: p.dirname(p.dirname(manifest)), error: null);
    }
    return DartSdkPathProcessor.locate(Platform.resolvedExecutable, sdkPath: options.sdkPath);
  }

  static PackageConfig? _readPackages(String root, ReferenceImportOptions options) {
    if (options.packages.isEmpty && options.packageLibraries.isEmpty) {
      return null;
    }
    final custom = options.packageConfigPath;
    final config = custom == null ? _findPackageConfig(root) : File(custom);
    return config == null ? null : PackageConfig.parseBytes(config.readAsBytesSync(), config.uri);
  }

  static File? _findPackageConfig(String root) {
    var directory = Directory(root);
    while (true) {
      final config = File(p.join(directory.path, '.dart_tool', 'package_config.json'));
      if (config.existsSync()) {
        return config;
      }
      if (directory.parent.path == directory.path) {
        return null;
      }
      directory = directory.parent;
    }
  }
}
