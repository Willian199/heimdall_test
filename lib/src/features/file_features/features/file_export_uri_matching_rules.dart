import 'package:heimdall_test/heimdall_test.dart';

/// Predicate-side DSL for export URI regex rules.
extension FileExportUriMatchingPredicateRules on FilePredicateBuilder {
  /// Selects files that export a URI matching [pattern].
  FilePredicateBuilder exportUriMatching(RegExp pattern) {
    return satisfy(_fileExportsUriMatching(pattern));
  }

  /// Selects files that do not export a URI matching [pattern].
  FilePredicateBuilder notExportUriMatching(RegExp pattern) {
    return satisfy(_fileDoesNotExportUriMatching(pattern));
  }

  /// Selects files that export every URI pattern in [patterns].
  FilePredicateBuilder exportAllUrisMatching(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        patternList.map(_fileExportsUriMatching),
        description: 'export all URIs matching ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects files that export at least one URI pattern in [patterns].
  FilePredicateBuilder exportAnyUriMatching(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        patternList.map(_fileExportsUriMatching),
        description: 'export any URI matching ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Selects files that export none of the URI patterns in [patterns].
  FilePredicateBuilder exportNoUrisMatching(Iterable<RegExp> patterns) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        patternList.map(_fileExportsUriMatching),
        description: 'export no URI matching ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for export URI regex rules.
extension FileExportUriMatchingShouldRules on FileShouldBuilder {
  /// Requires matching files to export a URI matching [pattern].
  HeimdallRule<HeimdallSourceFile> exportUriMatching(RegExp pattern) {
    return satisfy(_fileShouldExportUriMatching(pattern));
  }

  /// Requires matching files to not export a URI matching [pattern].
  HeimdallRule<HeimdallSourceFile> notExportUriMatching(RegExp pattern) {
    return satisfy(
      HeimdallCondition('not export URI matching ${pattern.displayPattern}', (
        item,
        _,
      ) {
        final findings = [
          for (final directive in item.exportDirectives)
            if (directive.matchingUris(pattern.hasMatch).firstOrNull case final literal?)
              item.nodeFinding(
                directive,
                'exports forbidden URI matching ${pattern.displayPattern}',
                offset: literal.offset,
              ),
        ];

        return HeimdallFindings(
          subject: item,
          passed: findings.isEmpty,
          findings: findings,
        );
      }),
    );
  }

  /// Requires matching files to export every URI pattern in [patterns].
  HeimdallRule<HeimdallSourceFile> exportAllUrisMatching(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        patternList.map(_fileShouldExportUriMatching),
        description: 'export all URIs matching ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires matching files to export at least one URI pattern in [patterns].
  HeimdallRule<HeimdallSourceFile> exportAnyUriMatching(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        patternList.map(_fileShouldExportUriMatching),
        description: 'export any URI matching ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }

  /// Requires matching files to export none of the URI patterns in [patterns].
  HeimdallRule<HeimdallSourceFile> exportNoUrisMatching(
    Iterable<RegExp> patterns,
  ) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        patternList.map(_fileShouldExportUriMatching),
        description: 'export no URI matching ${patternList.map((pattern) => pattern.displayPattern).join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallSourceFile> _fileDoesNotExportUriMatching(RegExp pattern) {
  return HeimdallPredicate(
    'not export URI matching ${pattern.displayPattern}',
    (item, _) => !item.exportDirectives.any((directive) => directive.matchingUris(pattern.hasMatch).isNotEmpty),
  );
}

HeimdallPredicate<HeimdallSourceFile> _fileExportsUriMatching(
  RegExp pattern,
) {
  return HeimdallPredicate(
    'export URI matching ${pattern.displayPattern}',
    (item, _) => item.exportDirectives.any((directive) => directive.matchingUris(pattern.hasMatch).isNotEmpty),
  );
}

HeimdallCondition<HeimdallSourceFile> _fileShouldExportUriMatching(
  RegExp pattern,
) {
  return HeimdallCondition('export URI matching ${pattern.displayPattern}', (
    item,
    _,
  ) {
    final matchingDirective = item.exportDirectives.where((directive) => directive.matchingUris(pattern.hasMatch).isNotEmpty).firstOrNull;
    final findings = <HeimdallValidationInfo>[];
    if (matchingDirective != null) {
      findings.add(
        item.nodeFinding(
          matchingDirective,
          'exports URI matching ${pattern.displayPattern}',
          offset: matchingDirective.matchingUris(pattern.hasMatch).first.offset,
        ),
      );
    } else {
      findings.add(
        HeimdallValidationInfo(
          filePath: item.absolutePath,
          message: 'does not export a URI matching ${pattern.displayPattern}',
        ),
      );
    }
    return HeimdallFindings(
      subject: item,
      passed: matchingDirective != null,
      findings: findings,
    );
  });
}
