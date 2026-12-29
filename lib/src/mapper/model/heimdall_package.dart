import 'dart:collection';

import 'package:analyzer/dart/analysis/features.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:meta/meta.dart';

/// Package identity and source configuration shared by its imported files.
///
/// A local package is linked to its project during assembly; [files] then lazily
/// selects that package's accepted physical snapshots. A package created through
/// [HeimdallPackage.reference] holds dependency metadata and the external files
/// materialized by its owning project's reference registry.
///
/// Models retain source inputs and canonical children. Analyzer contexts and
/// rule-specific resolution results are not retained.
final class HeimdallPackage {
  /// Creates source metadata for the importer's assembly operation.
  ///
  /// [rootPath], [name] and [featureSet] come from package metadata discovery.
  /// The assembler must attach the owning project before [files] is accessed.
  /// Creating metadata alone does not scan the package or read Dart files.
  @internal
  HeimdallPackage.source({
    required this.rootPath,
    required this.name,
    required this.featureSet,
    required this.referenceOptions,
    this.pubspecContent,
    this.languageVersion,
  }) : origin = HeimdallPackageOrigin.local;

  /// Describes a consultation package whose files are materialized on demand.
  ///
  /// [origin] labels the supplied provenance and [referenceOptions] supplies its
  /// permissions. The configuration is accepted as data, without locating or
  /// parsing a library. [files] grows as permitted libraries are first read.
  HeimdallPackage.reference({
    required this.rootPath,
    required this.name,
    required this.origin,
    required this.featureSet,
    required this.referenceOptions,
    this.pubspecContent,
    this.languageVersion,
    HeimdallProject? project,
  }) : _project = project;

  /// Absolute package root, used for URI and package configuration lookup.
  final String rootPath;

  /// Declared package name; absent for trees without package metadata.
  final String? name;

  /// Origin of these sources.
  final HeimdallPackageOrigin origin;

  /// Immutable permissions and SDK selection for consultation.
  final ReferenceImportOptions referenceOptions;

  /// Language feature set to use when parsing this package's selected sources.
  ///
  /// The local metadata reader derives it from the manifest's SDK constraint.
  /// Consultation metadata may instead supply its own feature configuration.
  final FeatureSet featureSet;

  /// Written SDK constraint, when available.
  ///
  /// Despite the field name, local imports store text such as `^3.11.0`, not
  /// just a concrete language version. [featureSet] holds the parser selection.
  final String? languageVersion;

  /// Original manifest text captured during package metadata discovery, if any.
  ///
  /// YAML nodes are not retained. This value does not update if the manifest
  /// changes after import, and may be absent on consultation metadata.
  final String? pubspecContent;

  late final HeimdallProject? _project;
  final _referenceFiles = <HeimdallFile>[];
  final _libraries = <Uri, ReferenceLibrary>{};

  /// Library handles sharing this package's canonical source models.
  Map<Uri, ReferenceLibrary> get libraries => UnmodifiableMapView(_libraries);

  /// Adds a physical source after its file/unit links have been initialized.
  @internal
  void addReferenceFile(HeimdallFile file) => _referenceFiles.add(file);

  /// Records a library materialized under this package's identity.
  @internal
  void addReferenceLibrary(ReferenceLibrary library) => _libraries[Uri.parse(library.uri)] = library;

  /// Local selection or a read-only view of materialized reference files.
  ///
  /// Local packages filter the accepted files by package identity. Reference
  /// packages expose their materialized files as a read-only live view. Neither
  /// branch enumerates source directories or evaluates declarations or members.
  late final List<HeimdallFile> files = origin == HeimdallPackageOrigin.local
      ? List.unmodifiable(_project?.validationFiles.where((file) => identical(file.package, this)) ?? const <HeimdallFile>[])
      : UnmodifiableListView(_referenceFiles);

  /// Sets the owning snapshot without materializing this package's file list.
  ///
  /// [project] must already contain this package instance in its package list,
  /// otherwise an [ArgumentError] is thrown. The link is assigned once; reference
  /// packages receive their owner during construction instead.
  @internal
  void attachProject(HeimdallProject project) {
    if (!project.packages.contains(this)) {
      throw ArgumentError('The package must belong to the imported selection.');
    }

    _project = project;
  }
}
