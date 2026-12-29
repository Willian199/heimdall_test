import 'package:heimdall_test/src/mapper/importer/reference_import_options.dart';
import 'package:heimdall_test/src/mapper/model/reference_source_registry.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;

/// Canonical consultation handle linked to its project's source registry.
@immutable
final class ReferenceLibrary {
  /// Captures identity, ownership and permissions without reading source files.
  @internal
  const ReferenceLibrary(this.uri, this.packageRoot, this.options, {required this.registry});

  /// Canonical source state owning this library's files and model identity.
  @internal
  final ReferenceSourceRegistry registry;

  /// Fully qualified SDK/package URI.
  final String uri;

  /// Owning package's configuration root.
  final String packageRoot;

  /// Permissions used to resolve every step of a consultation path.
  final ReferenceImportOptions options;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReferenceLibrary &&
          identical(registry, other.registry) &&
          uri == other.uri &&
          p.equals(packageRoot, other.packageRoot) &&
          identical(options, other.options);

  @override
  int get hashCode => Object.hash(uri, p.hash(packageRoot), options, identityHashCode(registry));
}
