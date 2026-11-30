/// Architecture testing DSL for Dart source trees.
///
/// Import source with `HeimdallFileImporter`, build rules through `Heimdall`,
/// and assert the returned `HeimdallReport` in tests.
library;

// Re-export implementation types so package sources can use this barrel while
// keeping their @internal contract for consumers.
// ignore: invalid_export_of_internal_element
export 'src/core.dart';
export 'src/features/class_features/export.dart';
export 'src/features/file_features/export.dart';
export 'src/features/member_features/export.dart';
export 'src/heimdall.dart';
export 'src/library_rules.dart';
export 'src/plugins.dart';
