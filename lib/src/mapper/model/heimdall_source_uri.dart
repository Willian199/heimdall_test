import 'package:analyzer/dart/ast/ast.dart';
import 'package:heimdall_test/src/mapper/processor/source_uri_collector.dart';

/// One written URI occurrence, without a resolved destination or retained reader.
///
/// A source can contain several occurrences for one conditional import or export.
/// Each retains the parent directive and the decoded URI literal text; repeated
/// alternatives remain separate entries, even when their text is identical.
///
/// Parsing, syntax validation and lexical relative paths are derived once on
/// first access. These source-only facts do not prove a target exists or select
/// which conditional branch will be active at runtime.
final class HeimdallSourceUri {
  /// Captures original syntax and physical source identity during collection.
  ///
  /// [directive] is the enclosing AST node, [target] is one literal's decoded
  /// value, and [originPath] is the absolute path of the file containing it.
  /// The constructor performs no URI validation, lookup or filesystem reads.
  HeimdallSourceUri(this.directive, this.target, this.originPath);

  /// Original directive containing this URI branch.
  final Directive directive;

  /// Decoded URI literal value, which may still have malformed URI syntax.
  ///
  /// Quotes and escape spelling are not retained in this string; the directive
  /// preserves the original AST. Named `part of` values have no URI occurrence.
  final String target;

  /// Physical source path used by lexical destination queries.
  ///
  /// A relative target is interpreted from this file's directory, including
  /// when the containing source is itself a library part.
  final String originPath;

  /// Parsed written URI, or null when parsing fails.
  late final Uri? uri = Uri.tryParse(target);

  /// Whether the written URI satisfies the supported syntax policy.
  late final bool isValid = const SourceUriCollector().isValid(this);

  /// Lexical relative destination, independent of file existence or selection.
  late final Uri? relativeDestination = const SourceUriCollector().relativeDestination(this);

  /// Whether the occurrence belongs to a part or part-of directive.
  late final bool isPart = directive is PartDirective || directive is PartOfDirective;
}
