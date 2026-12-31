import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/relationships/heimdall_declaration_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for class type name regex rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassHaveTypeNameMatchingPredicateRules on ClassPredicateBuilder {
  /// Selects declarations whose names match [regex].
  ClassPredicateBuilder haveTypeNameMatching(RegExp regex, {TypeResolution resolution = TypeResolution.textual, String? fromPackage}) {
    return satisfy(
      HeimdallPredicate(
        'have type name matching ${regex.pattern}'.withPackageOrigin(fromPackage, resolution: resolution),
        (item, project) => item.matchesTypeNameWhere(project, (value) => regex.hasMatch(value), resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects declarations whose names do not match [regex].
  ClassPredicateBuilder notHaveTypeNameMatching(RegExp regex, {TypeResolution resolution = TypeResolution.textual, String? fromPackage}) {
    return satisfy(
      HeimdallPredicate(
        'not have type name matching ${regex.pattern}'.withPackageOrigin(fromPackage, resolution: resolution),
        (item, project) => !item.matchesTypeNameWhere(project, (value) => regex.hasMatch(value), resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects declarations whose names match at least one regex in [patterns].
  ClassPredicateBuilder haveTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        patternList.map(
          (pattern) => HeimdallPredicate<HeimdallDeclaration>(
            'have type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
            (item, project) =>
                item.matchesTypeNameWhere(project, (value) => pattern.hasMatch(value), resolution: resolution, fromPackage: fromPackage),
          ),
        ),
        description: 'have type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects declarations whose names match every regex in [patterns].
  ClassPredicateBuilder haveTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        patternList.map(
          (pattern) => HeimdallPredicate<HeimdallDeclaration>(
            'have type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
            (item, project) =>
                item.matchesTypeNameWhere(project, (value) => pattern.hasMatch(value), resolution: resolution, fromPackage: fromPackage),
          ),
        ),
        description: 'have type name matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects declarations whose names match none of [patterns].
  ClassPredicateBuilder haveTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        patternList.map(
          (pattern) => HeimdallPredicate<HeimdallDeclaration>(
            'have type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
            (item, project) =>
                item.matchesTypeNameWhere(project, (value) => pattern.hasMatch(value), resolution: resolution, fromPackage: fromPackage),
          ),
        ),
        description: 'have type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

/// Condition-side DSL for class type name regex rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassHaveTypeNameMatchingShouldRules on ClassShouldBuilder {
  /// Requires matching class type names to match [regex].
  HeimdallRule<HeimdallDeclaration> haveTypeNameMatching(RegExp regex, {TypeResolution resolution = TypeResolution.textual, String? fromPackage}) {
    return satisfy(_classShouldHaveTypeNameMatching(regex, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching class type names to not match [regex].
  HeimdallRule<HeimdallDeclaration> notHaveTypeNameMatching(RegExp regex, {TypeResolution resolution = TypeResolution.textual, String? fromPackage}) {
    return satisfy(_classShouldNotHaveTypeNameMatching(regex, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching class type names to match at least one regex in [patterns].
  HeimdallRule<HeimdallDeclaration> haveTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        patternList.map((value) => _classShouldHaveTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'have type name matching any of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires matching class type names to match every regex in [patterns].
  HeimdallRule<HeimdallDeclaration> haveTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        patternList.map((value) => _classShouldHaveTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'have type name matching all of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires matching class type names to match none of [patterns].
  HeimdallRule<HeimdallDeclaration> haveTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final patternList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        patternList.map((value) => _classShouldHaveTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'have type name matching none of ${patternList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldHaveTypeNameMatching(
  RegExp pattern, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallCondition('have type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution), (
    item,
    project,
  ) {
    final matches = item.matchesTypeNameWhere(project, (value) => pattern.hasMatch(value), resolution: resolution, fromPackage: fromPackage);
    final location = matches ? item.sourceLocationAt(item.node.nameOffset) : null;
    final findings = [
      if (location != null)
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: location.line,
          column: location.column,
          message: '${item.name} matches ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
        )
      else
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: item.line,
          message: '${item.name} should match ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
        ),
    ];
    return HeimdallFindings(
      subject: item,
      passed: matches,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallDeclaration> _classShouldNotHaveTypeNameMatching(
  RegExp pattern, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallCondition('not have type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution), (
    item,
    project,
  ) {
    final matches = item.matchesTypeNameWhere(project, (value) => pattern.hasMatch(value), resolution: resolution, fromPackage: fromPackage);
    final location = matches ? item.sourceLocationAt(item.node.nameOffset) : null;
    final findings = [
      if (location != null)
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: location.line,
          column: location.column,
          message: '${item.name} has prohibited type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
        ),
    ];

    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}
