import 'package:analyzer/dart/ast/ast.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/enum/source_uri_kind.dart';
import 'package:heimdall_test/src/util/extension/directive_resolution_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Shared queries for [UriBasedDirective] nodes.
extension UriBasedDirectiveExtension on UriBasedDirective {
  /// Whether at least one branch refers to the Dart SDK.
  bool get hasDartUri => matchingUris((uri) => uri.uriKind == SourceUriKind.dart).isNotEmpty;

  /// Whether at least one branch refers to a package library.
  bool get hasPackageUri => matchingUris((uri) => uri.uriKind == SourceUriKind.package).isNotEmpty;

  /// Whether at least one branch uses a relative URI.
  bool get hasRelativeUri => matchingUris((uri) => uri.uriKind == SourceUriKind.relative).isNotEmpty;

  /// Whether at least one URI contains an upward path segment.
  bool get hasUpwardRelativeUri => matchingUris((uri) => uri.hasUpwardPathSegments).isNotEmpty;

  /// Whether at least one branch names a file in its own directory.
  bool get hasSameDirectoryRelativeUri => matchingUris((uri) => uri.isSameDirectoryRelativeUri).isNotEmpty;

  /// Whether a local dependency branch lacks a resolved target.
  bool isUnresolvedLocalDirective(HeimdallProject project) {
    final localUris = matchingUris((uri) {
      final kind = uri.uriKind;

      return kind == SourceUriKind.relative || kind == SourceUriKind.package;
    });

    if (localUris.isEmpty) {
      return false;
    }

    return project.resolveDirective(this).hasUnresolvedLocalTarget;
  }

  /// URI literals matching a rule, including every conditional branch.
  Iterable<StringLiteral> matchingUris(bool Function(String) matches) sync* {
    if (uri.stringValue case final value? when matches(value)) {
      yield uri;
    }

    final configurations = switch (this) {
      ImportDirective(:final configurations) || ExportDirective(:final configurations) => configurations,
      _ => <Configuration>[],
    };

    for (final configuration in configurations) {
      final literal = configuration.uri;

      if (literal.stringValue case final value? when matches(value)) {
        yield literal;
      }
    }
  }
}
