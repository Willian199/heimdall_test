import 'package:heimdall_test/src/util/enum/source_uri_kind.dart';
import 'package:meta/meta.dart';

abstract final class _RegexPatterns {
  static final camelCaseBoundary = RegExp('([a-z0-9])([A-Z])');
  static final acronymBoundary = RegExp('([A-Z]+)([A-Z][a-z])');
}

/// Shared queries for [String] nodes.
extension StringExtension on String {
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

  /// Omits nullable suffixes at every level of a textual type name when requested.
  ///
  /// The named type `Null` is retained; only `?` suffixes are removed.
  String forTypeNameComparison({required bool strictNullability}) => strictNullability ? this : replaceAll('?', '');

  /// Matches a type name, checking generic arguments only when [expected]
  /// includes them. A bare name such as `State` also matches `State<Value>`.
  ///
  /// [strictNullability] controls nullable suffixes at every nesting level.
  bool matchesTypeName(String expected, {required bool strictNullability}) {
    final actualName = forTypeNameComparison(strictNullability: strictNullability).normalizedTypeName;
    final expectedName = expected.forTypeNameComparison(strictNullability: strictNullability).normalizedTypeName;

    if (actualName == expectedName) {
      return true;
    }

    if (actualName.endsWith('?') != expectedName.endsWith('?')) {
      return false;
    }

    final actualBase = actualName.forTypeNameComparison(strictNullability: false);
    final expectedBase = expectedName.forTypeNameComparison(strictNullability: false);
    final typeArguments = actualBase.indexOf('<');
    return typeArguments > 0 && actualBase.endsWith('>') && actualBase.substring(0, typeArguments) == expectedBase;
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
      previousIdentifier = identifier;
      pendingSpace = false;
    }

    return buffer.toString();
  }
}
