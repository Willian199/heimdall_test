export '../util/export.dart';
export '../util/extension/directive_extension.dart';
export '../util/extension/extension_access_occurrence_extension.dart';
export '../util/extension/heimdall_declaration_extension.dart';
export '../util/extension/heimdall_member_extension.dart';
export '../util/extension/heimdall_project_extension.dart';
export '../util/extension/heimdall_source_file_extension.dart';
export '../util/extension/reference_library_extension.dart';
export '../util/extension/static_types/heimdall_member_extension.dart';
export 'importer/dart_sdk_path.dart';
export 'model/heimdall_models.dart';
export 'processor/reference_source_reader.dart';

/// Simple predicate for Dart elements.
///
/// Kept as a convenience for APIs that accept filter functions without
/// depending on the complete Heimdall DSL.
///
/// Example:
/// ```dart
/// HeimdallElementPredicate<CompilationUnitMember> publicOnly =
///     (element) => element.name.startsWith('_') == false;
/// ```
typedef HeimdallElementPredicate<T> = bool Function(T element);
