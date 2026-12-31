import 'package:heimdall_test/src/util/enum/source_uri_kind.dart';
import 'package:heimdall_test/src/util/enum/type_resolution.dart';
import 'package:heimdall_test/src/util/extension/uri_extension.dart';
import 'package:meta/meta.dart';

abstract final class _RegexPatterns {
  static final camelCaseBoundary = RegExp('([a-z0-9])([A-Z])');
  static final acronymBoundary = RegExp('([A-Z]+)([A-Z][a-z])');
}

/// Shared queries for [String] nodes.
extension StringExtension on String {
  /// Includes the declaring package in a rule description and validates its name.
  @internal
  String withPackageOrigin(String? fromPackage, {TypeResolution resolution = TypeResolution.direct}) {
    resolution.checkPackage(fromPackage);
    if (resolution == TypeResolution.textual) {
      return '$this (as written)';
    }
    if (fromPackage == null) {
      return this;
    }
    if (!SourceUriSyntax.isValidPackageName(fromPackage)) {
      throw ArgumentError.value(fromPackage, 'fromPackage', 'Expected a Dart package name.');
    }
    return '$this from package $fromPackage';
  }

  /// Negates a requirement, cancelling only an existing leading `not`.
  /// Names, quoted source and compound grouping retain their original text.
  @internal
  String negateDescription({bool parenthesize = true}) {
    const prefix = 'not ';

    if (startsWith(prefix)) {
      return substring(prefix.length);
    }

    return parenthesize ? 'not ($this)' : 'not $this';
  }

  /// Normalizes type formatting without joining distinct identifier tokens.
  String get normalizedTypeName => _StringExtensionSyntax._normalizeTypeWhitespace(this);

  /// Matches type names with optional outer arguments and per-type markers.
  /// An unmarked position accepts either spelling, `?` requires a nullable
  /// spelling and `!` requires a non-nullable one.
  bool matchesTypeName(String expected) {
    if (this == expected) {
      return true;
    }
    // Most candidates differ in their first identifier. Reject those before
    // normalizing whitespace or inspecting the rest of a generic signature.
    final left = trimLeft();
    final right = expected.trimLeft();
    if (left.isEmpty || right.isEmpty || left.codeUnitAt(0) != right.codeUnitAt(0)) {
      return false;
    }
    final actual = left.normalizedTypeName;
    final query = right.normalizedTypeName;
    if (actual == query) {
      return true;
    }
    // A bare outer name skips the entire argument list, including any
    // nullable arguments. The marker after the list belongs to the outer type.
    final start = actual.indexOf('<');
    if (start > 0 && !query.contains('<') && (actual.endsWith('>') || actual.endsWith('>?'))) {
      final nullable = actual.endsWith('?');
      final marked = query.endsWith('?') || query.endsWith('!');
      return query.length == start + (marked ? 1 : 0) &&
          actual.startsWith(marked ? query.substring(0, start) : query) &&
          (!marked || nullable == query.endsWith('?'));
    }
    if (!actual.contains('?') && !query.contains('!')) {
      return false;
    }
    var index = 0;
    for (var i = 0; i < query.length; i++) {
      final token = query[i];
      final nullable = index < actual.length && actual[index] == '?';
      if (token == '!') {
        if (nullable || i == 0 || '?!<,([{ '.contains(query[i - 1]) || i + 1 < query.length && !',>)]} '.contains(query[i + 1])) {
          return false;
        }
        continue;
      }
      if (nullable && token != '?') {
        index++;
      }
      if (index == actual.length || actual[index] != token) {
        return false;
      }
      index++;
    }
    return index == actual.length || index == actual.length - 1 && actual.endsWith('?');
  }

  /// Converts camelCase and PascalCase names to snake_case, retaining acronyms.
  String toSnakeCase() => replaceAllMapped(
    _RegexPatterns.camelCaseBoundary,
    (match) => '${match.group(1)}_${match.group(2)}',
  ).replaceAllMapped(_RegexPatterns.acronymBoundary, (match) => '${match.group(1)}_${match.group(2)}').toLowerCase();

  /// The kind of dependency represented by this URI.
  SourceUriKind get uriKind {
    if (startsWith('dart:')) {
      return SourceUriKind.dart;
    }

    if (startsWith('package:')) {
      return SourceUriKind.package;
    }

    return Uri.tryParse(this)?.hasScheme == false ? SourceUriKind.relative : SourceUriKind.other;
  }

  /// Whether the URI text contains an upward path segment.
  bool get hasUpwardPathSegments => this == '..' || startsWith('../') || contains('/../');

  /// Whether this relative URI names a file in the current directory.
  bool get isSameDirectoryRelativeUri {
    if (Uri.tryParse(this)?.hasScheme != false || hasUpwardPathSegments) {
      return false;
    }

    return !contains('/') || startsWith('./') && !substring(2).contains('/');
  }
}

// Remove formatting whitespace while retaining boundaries between identifiers.
// For example, `(int value, int)` must remain distinct from `(intvalue, int)`.

/// Stateless source operations; no computed result is retained.
abstract final class _StringExtensionSyntax {
  static String _normalizeTypeWhitespace(String value) {
    final buffer = StringBuffer();
    var pendingSpace = false;
    var previousIdentifier = false;

    for (var index = 0; index < value.length; index++) {
      final character = value[index];

      if (character.trim().isEmpty) {
        pendingSpace = true;
        continue;
      }

      final code = value.codeUnitAt(index);
      final identifier = code >= 48 && code <= 57 || code >= 65 && code <= 90 || code >= 97 && code <= 122 || code == 95 || code == 36 || code > 127;

      if (pendingSpace && previousIdentifier && identifier) {
        buffer.write(' ');
      }

      buffer.write(character);
      previousIdentifier = identifier || character == '?' || character == '!';
      pendingSpace = false;
    }

    return buffer.toString();
  }
}
