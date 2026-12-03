import 'package:path/path.dart' as p;

/// Returns whether [path] satisfies [pattern].
///
/// Used by path predicates, conditions and layer definitions. Callers supply
/// paths relative to the imported root: with the default `lib/` import,
/// `lib/data/model.dart` is checked as `data/model.dart`. This function compares
/// strings; it does not scan directories or import files. Both arguments are
/// normalized by [normalizePath], and comparisons are case-sensitive.
///
/// **Wildcards.** `*` matches zero or more characters within one path segment;
/// it never crosses `/`. `**` can cross `/`, and `**/` matches zero or more
/// directory levels. A wildcard pattern must match the entire normalized path,
/// rather than just a substring.
///
/// | Pattern | Matches | Does not match |
/// | --- | --- | --- |
/// | `*.dart` | `main.dart` | `data/user.dart` |
/// | `**/*.dart` | `main.dart`, `data/user.dart`, `features/login/login.dart` | `notes.txt` |
/// | `data/*.dart` | `data/user.dart` | `data/repositories/user_repository.dart` |
/// | `data/**/*.dart` | `data/user.dart`, `data/repositories/user_repository.dart` | `main.dart` |
/// | `data/**` | `data/user.dart`, `data/models/schema.txt` | `domain/user.dart` |
/// | `**/data/*.dart` | `data/user.dart`, `features/login/data/user.dart` | `features/login/data/models/user.dart` |
/// | `**/data/**/*.dart` | `data/user.dart`, `features/login/data/models/user.dart` | `features/login/domain/user.dart` |
/// | `features/*/domain/*.dart` | `features/login/domain/user.dart` | `features/admin/login/domain/user.dart` |
///
/// Combining tokens does not change their meaning. In `data/**/*_repository.dart`,
/// `data/` fixes the starting directory, `**/` permits any number of nested
/// directories, and `*_repository.dart` restricts the final file name. The pattern
/// matches both `data/user_repository.dart` and `data/repositories/user_repository.dart`.
///
/// A leading `/` on a wildcard pattern allows matching from any path segment;
/// it does not designate a filesystem root. For example, `/data/**/*.dart`
/// matches both `data/user.dart` and `features/login/data/user.dart`, much like
/// `**/data/**/*.dart`. These are custom path patterns, not full shell globs:
/// `?`, bracket character classes and brace alternatives are not operators.
///
/// **Plain patterns.** After normalization, a pattern with no `/`, `.` or `*`
/// uses `contains` on the list of path segments. Thus `data` matches a complete
/// segment at any depth, like `..data..`: it matches `data/user.dart`,
/// `features/data/user.dart`, `features/data` and `data`, but excludes
/// `database/user.dart` and `metadata.dart`.
///
/// A plain pattern containing `/` or `.` requires equality with the entire
/// normalized path: `data/repository` matches only `data/repository`, and
/// `user.dart` matches only `user.dart`, not `domain/user.dart` or
/// `other_user.dart`. The first path segment never changes this rule.
/// Use `data/**` for descendants of the root's `data/`, `**/data/repository/**`
/// for descendants of that directory sequence at any depth, and `**/user.dart`
/// for that complete file name at any depth. Pattern tokens described above
/// and below take precedence over plain matching.
///
/// **ArchUnit-style patterns.** `..service..` matches a complete `service` segment
/// anywhere, and `..data/service..` matches that segment sequence. In other
/// patterns containing `..`, each `..` behaves as a wildcard across segments.
/// `(*)` requires a nonempty single segment, while `(**)` requires a nonempty
/// sequence that may cross `/`.
///
/// Captures here only test whether the full path matches. In particular,
/// `features/(*)` does not match `features/login/user.dart`; append `/**` when
/// using it to select files. [captureSlicePathSegment] has a separate slice-root
/// convention: a trailing `(*)` also includes that slice's descendants.
///
/// ```dart
/// pathMatches('main.dart', '*.dart'); // true
/// pathMatches('domain/user.dart', '*.dart'); // false
/// pathMatches('domain/user.dart', '**/*.dart'); // true
/// pathMatches('data/user_repository.dart', 'data/**/*_repository.dart'); // true
/// pathMatches('data/repositories/user_repository.dart', 'data/**/*_repository.dart'); // true
/// pathMatches('features/login/data/user.dart', 'data'); // true
/// pathMatches('database/user.dart', 'data'); // false
/// pathMatches('database/user.dart', '..data..'); // false
/// pathMatches('features/login/data/user.dart', '**/data/**'); // true
/// pathMatches('data/models/user.dart', 'data/models'); // false
/// pathMatches('data/models/user.dart', 'data/models/**'); // true
/// ```
///
/// Additional examples with explicit paths:
///
/// ```dart
/// pathMatches('lib/src/user/data/repository.dart', 'data'); // true
/// pathMatches('lib/src/user/data/repository.dart', 'lib/src/user/data'); // false
/// pathMatches('lib/src/user/data/repository/foo.dart', 'data/repository'); // false
/// pathMatches('lib/src/user/data/repository.dart', 'lib/src/user/data/**'); // true
/// pathMatches('lib/src/user/service/foo.dart', '..service..'); // true
/// pathMatches('lib/src/user/data/service/foo.dart', '..data/service..'); // true
/// pathMatches('lib/src/user/data/foo_impl.dart', '/data/**/*impl.dart'); // true
/// ```
bool pathMatches(String path, String pattern) {
  final normalizedPath = normalizePath(path);
  final normalizedPattern = normalizePath(pattern);

  if (_isSegmentWildcardPattern(normalizedPattern)) {
    final token = normalizedPattern.substring(2, normalizedPattern.length - 2);
    return '/$normalizedPath/'.contains('/$token/');
  }

  if (normalizedPattern.contains('..')) {
    return _patternRegex(normalizedPattern).hasMatch(normalizedPath);
  }
  if (normalizedPattern.contains('*') || normalizedPattern.contains('(*)') || normalizedPattern.contains('(**)')) {
    return _patternRegex(normalizedPattern).hasMatch(normalizedPath);
  }
  if (normalizedPattern.contains('/') || normalizedPattern.contains('.')) {
    return normalizedPath == normalizedPattern;
  }
  return normalizedPath.split('/').contains(normalizedPattern);
}

/// Captures the slice segment matched by the first `(*)` in [pattern].
///
/// The full [pattern] must match [path]. When [pattern] ends with `(*)`, it is
/// treated as a slice root and also matches descendants of the captured segment.
/// The pattern supports the same wildcard syntax as [pathMatches].
/// Later `(*)` tokens must match nonempty segments, but only the first capture
/// becomes the slice name. `(**)` can match across segments without becoming
/// the slice identifier. Returns null if the complete pattern does not match or
/// if it contains no `(*)`.
///
/// ```dart
/// captureSlicePathSegment('features/login/user.dart', 'features/(*)'); // 'login'
/// captureSlicePathSegment('features/login/user.dart', 'features/*'); // null
/// captureSlicePathSegment('features/login/user.dart', 'features/(*)/*.dart'); // 'login'
/// ```
String? captureSlicePathSegment(String path, String pattern) {
  final normalizedPath = normalizePath(path);
  final normalizedPattern = normalizePath(pattern);
  if (!normalizedPattern.contains('(*)')) {
    return null;
  }
  return _sliceCaptureRegex(normalizedPattern).firstMatch(normalizedPath)?.group(1);
}

/// Normalizes [path]'s separators and lexical `.`/`..` segments.
/// Returns `/` separators without making the path absolute or reading the
/// filesystem. Input is a filesystem path, not a `dart:` or `package:` URI.
String normalizePath(String path) => p.normalize(path).replaceAll(r'\', '/');

bool _isSegmentWildcardPattern(String pattern) {
  if (!pattern.startsWith('..') || !pattern.endsWith('..')) {
    return false;
  }
  final token = pattern.replaceAll('..', '').replaceAll('/', '');
  return token.isNotEmpty && !token.contains('*') && !token.contains('(');
}

RegExp _patternRegex(String pattern) {
  final matchFromAnySegment = pattern.startsWith('/');
  final effectivePattern = matchFromAnySegment ? pattern.substring(1) : pattern;
  final buffer = StringBuffer('^');
  if (matchFromAnySegment) {
    buffer.write('(?:.*/)?');
  }
  var index = 0;
  while (index < effectivePattern.length) {
    if (effectivePattern.startsWith('(**)', index)) {
      buffer.write('(.+)');
      index += 4;
    } else if (effectivePattern.startsWith('(*)', index)) {
      buffer.write('([^/]+)');
      index += 3;
    } else if (effectivePattern.startsWith('..', index)) {
      buffer.write('.*');
      index += 2;
    } else if (effectivePattern.startsWith('**/', index)) {
      buffer.write('(?:.*/)?');
      index += 3;
    } else if (effectivePattern.startsWith('**', index)) {
      buffer.write('.*');
      index += 2;
    } else if (effectivePattern[index] == '*') {
      buffer.write('[^/]*');
      index += 1;
    } else {
      buffer.write(RegExp.escape(effectivePattern[index]));
      index += 1;
    }
  }
  buffer.write(r'$');
  return RegExp(buffer.toString());
}

RegExp _sliceCaptureRegex(String pattern) {
  final matchFromAnySegment = pattern.startsWith('/');
  final effectivePattern = matchFromAnySegment ? pattern.substring(1) : pattern;
  final buffer = StringBuffer('^');
  if (matchFromAnySegment) {
    buffer.write('(?:.*/)?');
  }

  var captured = false;
  var index = 0;
  while (index < effectivePattern.length) {
    if (effectivePattern.startsWith('(**)', index)) {
      buffer.write('(?:.+)');
      index += 4;
    } else if (effectivePattern.startsWith('(*)', index)) {
      buffer.write(captured ? '(?:[^/]+)' : '([^/]+)');
      captured = true;
      index += 3;
    } else if (effectivePattern.startsWith('..', index)) {
      buffer.write('.*');
      index += 2;
    } else if (effectivePattern.startsWith('**/', index)) {
      buffer.write('(?:.*/)?');
      index += 3;
    } else if (effectivePattern.startsWith('**', index)) {
      buffer.write('.*');
      index += 2;
    } else if (effectivePattern[index] == '*') {
      buffer.write('[^/]*');
      index += 1;
    } else {
      buffer.write(RegExp.escape(effectivePattern[index]));
      index += 1;
    }
  }
  if (effectivePattern.endsWith('(*)')) {
    buffer.write('(?:/.*)?');
  }
  buffer.write(r'$');
  return RegExp(buffer.toString());
}
