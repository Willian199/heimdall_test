export 'importer/dart_sdk_path.dart';
export 'importer/import_cache.dart';
export 'importer/package_context.dart';
export 'importer/source_file_discovery.dart';
export 'importer/source_file_parser.dart';
export 'model/dependency_resolver.dart';
export 'model/executable_ast_index.dart';
export 'model/heimdall_declaration.dart';
export 'model/heimdall_dependency.dart';
export 'model/heimdall_member.dart';
export 'model/heimdall_package.dart';
export 'model/heimdall_project.dart';
export 'model/heimdall_source_file.dart';
export 'model/library_scope_index.dart';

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
