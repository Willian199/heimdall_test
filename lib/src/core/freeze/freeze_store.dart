import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/core/freeze/finding_paths.dart';
import 'package:meta/meta.dart';

/// Original analysis coverage required before pruning any baseline finding.
@internal
final class FreezeScope {
  FreezeScope(this.root, Set<String> files) : files = Set.unmodifiable(files);

  factory FreezeScope.fromProject(HeimdallProject project, FindingPaths paths) => FreezeScope(
    paths.scopeRoot,
    project.files.map((file) => paths.relative(file.absolutePath)).toSet(),
  );

  factory FreezeScope.fromJson(Object? value, String storePath) {
    if (value is! Map<String, dynamic> || value['root'] is! String || value['files'] is! List) {
      throw FormatException('Invalid freeze analysis scope at $storePath.');
    }

    final files = <String>{};
    for (final Object? path in value['files'] as List) {
      if (path is! String || !files.add(path)) {
        throw FormatException('Invalid or duplicate freeze scope paths at $storePath.');
      }
    }

    return FreezeScope(value['root'] as String, files).._validate(storePath);
  }

  final String root;
  final Set<String> files;

  bool covers(String currentRoot, Set<String> coveredFiles) => currentRoot == root && coveredFiles.containsAll(files);

  void _validate(String storePath) {
    if (!FindingPaths.isRelativePath(root) || !files.every((file) => FindingPaths.isRelativePath(file, allowRoot: false))) {
      throw FormatException(
        'Freeze scope paths at $storePath must be normalized relative paths. Regenerate and review the baseline.',
      );
    }
  }

  Map<String, Object> toJson() => {'root': root, 'files': files.toList()..sort()};
}

/// Validated baseline contents and their original analysis scope.
@internal
final class FreezeBaseline {
  const FreezeBaseline(this.entries, this.scope);

  final List<FreezeEntry> entries;
  final FreezeScope scope;
}

/// A portable occurrence identity and the number of accepted instances.
@internal
final class FreezeEntry {
  const FreezeEntry(this.key, this.filePath, [this.count = 1]);

  final String key;
  final String? filePath;
  final int count;

  FreezeEntry withCount(int count) => FreezeEntry(key, filePath, count);

  Map<String, Object?> toJson() => {'key': key, 'filePath': filePath, 'count': count};
}

/// Validates and serializes baselines independently of their storage backend.
@internal
final class FreezeStore {
  const FreezeStore(this.storage, this.configuration);

  final FreezeBaselineStore storage;
  final Map<String, Object?> configuration;
  String get path => storage.description;

  FreezeBaseline? read() {
    final content = storage.read();
    if (content == null) {
      return null;
    }

    final decoded = _decodeBaseline(content);
    if (!const DeepCollectionEquality().equals(decoded['configuration'], configuration)) {
      throw StateError(
        'Freeze identity configuration differs from the baseline at $path. Review and replace it before changing ruleId or identity settings.',
      );
    }

    final scope = FreezeScope.fromJson(decoded['scope'], path);
    final entries = _readEntries(decoded['entries'] as List, scope.root);
    return FreezeBaseline(entries, scope);
  }

  Map<String, dynamic> _decodeBaseline(String content) {
    final Object? decoded;
    try {
      decoded = jsonDecode(content);
    } on FormatException catch (error) {
      throw FormatException('Invalid freeze baseline at $path: ${error.message}');
    }

    if (decoded is List) {
      throw FormatException(
        'Legacy freeze baseline at $path. Replace it with a reviewed versioned baseline; legacy source identities cannot be recovered.',
      );
    }

    if (decoded is! Map<String, dynamic> || decoded['version'] is! int || decoded['version'] != 1 || decoded['entries'] is! List) {
      throw FormatException(
        'Invalid or unsupported freeze baseline at $path. Expected version 1 with scan-relative identities. Regenerate and review the baseline.',
      );
    }

    return decoded;
  }

  List<FreezeEntry> _readEntries(List<dynamic> values, String scanRoot) {
    final keys = <String>{};
    final entries = <FreezeEntry>[];

    for (final value in values) {
      if (value case {
        'key': final String key,
        'filePath': final String? filePath,
        'count': final int count,
      } when key.isNotEmpty && count > 0 && keys.add(key)) {
        _validateIdentity(key, filePath, scanRoot);
        entries.add(FreezeEntry(key, filePath, count));
        continue;
      }

      throw FormatException(
        'Invalid or duplicate freeze entry at $path. Each identity needs a positive integer count and a unique key.',
      );
    }

    return entries;
  }

  void _validateIdentity(String key, String? filePath, String scanRoot) {
    final Object? identity;
    try {
      identity = jsonDecode(key);
    } on FormatException {
      throw FormatException('Invalid freeze identity at $path.');
    }

    if (identity is! List || identity.length != 6 && identity.length != 7) {
      throw FormatException('Invalid freeze identity shape at $path.');
    }

    if (!_isIdentity(identity, scanRoot) || filePath != (identity[2] == '.' ? null : identity[2]) || jsonEncode(identity) != key) {
      throw FormatException('Inconsistent freeze identity or file coverage at $path.');
    }
  }

  static bool _isIdentity(Object? identity, String scanRoot) {
    if (identity is! List || identity.length != 6 && identity.length != 7) {
      return false;
    }

    final hasAlternatives = identity.length == 7;
    final contextFromAlternatives = hasAlternatives && identity[5] == null && FreezeAlgorithm.values.any((mode) => mode.name == identity[0]);
    return (_isIdentityContext(identity[0], identity[5]) || contextFromAlternatives) &&
        identity[1] == scanRoot &&
        (identity[2] == null || FindingPaths.isRelativePath(identity[2])) &&
        identity[3] is String &&
        (identity[4] == null || identity[4] is String) &&
        (!hasAlternatives || _isAlternatives(identity[6], scanRoot));
  }

  static bool _isAlternatives(Object? value, String scanRoot) =>
      value is List &&
      value.isNotEmpty &&
      value.every(
        (alternative) => alternative is List && alternative.isNotEmpty && alternative.every((finding) => _isIdentity(finding, scanRoot)),
      );

  static bool _isIdentityContext(Object? mode, Object? context) => switch (mode) {
    'exactLocation' => context is List && context.length == 2 && context.every((value) => value == null || value is int),
    'ignoreLocation' => context is List && context.isEmpty,
    'sourceLine' => context is String,
    'tokens' => _isTokens(context),
    'structural' => switch (context) {
      [List<dynamic> symbols] => symbols.every(_isSymbol),
      [List<dynamic> symbols, final tokens] => symbols.every(_isSymbol) && _isTokens(tokens),
      _ => false,
    },
    _ => false,
  };

  static bool _isTokens(Object? value) =>
      value is List &&
      value.every(
        (token) => switch (token) {
          ['token' || 'comment' || 'whitespace', String _] => true,
          _ => false,
        },
      );

  static bool _isSymbol(Object? value) => switch (value) {
    String id => id.trim().isNotEmpty,
    ['unnamedExtension', final tokens] => _isTokens(tokens),
    ['function', String _, bool _, bool _] || ['method', String _, bool _, bool _, bool _] => true,
    [
      'class' ||
          'classAlias' ||
          'mixin' ||
          'enum' ||
          'extension' ||
          'extensionType' ||
          'alias' ||
          'constructor' ||
          'field' ||
          'variables' ||
          'variable',
      String _,
    ] =>
      true,
    _ => false,
  };

  void write(List<FreezeEntry> entries, FreezeScope scope) {
    scope._validate(path);
    for (final entry in entries) {
      _validateIdentity(entry.key, entry.filePath, scope.root);
    }

    entries.sort((left, right) => left.key.compareTo(right.key));
    final content = const JsonEncoder.withIndent('  ').convert({
      'version': 1,
      'configuration': configuration,
      'scope': scope.toJson(),
      'entries': entries.map((entry) => entry.toJson()).toList(),
    });
    storage.write('$content\n');
  }
}
