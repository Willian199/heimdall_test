import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/relationships/heimdall_declaration_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for class type name suffix rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassHaveTypeNameEndingWithPredicateRules on ClassPredicateBuilder {
  /// Selects declarations whose names end with [suffix].
  ClassPredicateBuilder haveTypeNameEndingWith(String suffix, {TypeResolution resolution = TypeResolution.textual, String? fromPackage}) {
    return satisfy(
      HeimdallPredicate(
        'have type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
        (item, project) => item.matchesTypeNameWhere(project, (value) => value.endsWith(suffix), resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects declarations whose names do not end with [suffix].
  ClassPredicateBuilder notHaveTypeNameEndingWith(String suffix, {TypeResolution resolution = TypeResolution.textual, String? fromPackage}) {
    return satisfy(
      HeimdallPredicate(
        'not have type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
        (item, project) => !item.matchesTypeNameWhere(project, (value) => value.endsWith(suffix), resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects declarations whose names end with at least one suffix in [suffixes].
  ClassPredicateBuilder haveTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        suffixList.map(
          (suffix) => HeimdallPredicate<HeimdallDeclaration>(
            'have type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
            (item, project) =>
                item.matchesTypeNameWhere(project, (value) => value.endsWith(suffix), resolution: resolution, fromPackage: fromPackage),
          ),
        ),
        description: 'have type name ending with any of ${suffixList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects declarations whose names end with every suffix in [suffixes].
  ClassPredicateBuilder haveTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.allOf(
        suffixList.map(
          (suffix) => HeimdallPredicate<HeimdallDeclaration>(
            'have type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
            (item, project) =>
                item.matchesTypeNameWhere(project, (value) => value.endsWith(suffix), resolution: resolution, fromPackage: fromPackage),
          ),
        ),
        description: 'have type name ending with all of ${suffixList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects declarations whose names end with none of [suffixes].
  ClassPredicateBuilder haveTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        suffixList.map(
          (suffix) => HeimdallPredicate<HeimdallDeclaration>(
            'have type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
            (item, project) =>
                item.matchesTypeNameWhere(project, (value) => value.endsWith(suffix), resolution: resolution, fromPackage: fromPackage),
          ),
        ),
        description: 'have type name ending with none of ${suffixList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for class type name suffix rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassHaveTypeNameEndingWithShouldRules on ClassShouldBuilder {
  /// Requires matching class type names to end with [suffix].
  HeimdallRule<HeimdallDeclaration> haveTypeNameEndingWith(String suffix, {TypeResolution resolution = TypeResolution.textual, String? fromPackage}) {
    return satisfy(_classShouldHaveTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching class type names to not end with [suffix].
  HeimdallRule<HeimdallDeclaration> notHaveTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_classShouldNotHaveTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching class type names to end with at least one suffix in [suffixes].
  HeimdallRule<HeimdallDeclaration> haveTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        suffixList.map((value) => _classShouldHaveTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'have type name ending with any of ${suffixList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires matching class type names to end with every suffix in [suffixes].
  HeimdallRule<HeimdallDeclaration> haveTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        suffixList.map((value) => _classShouldHaveTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'have type name ending with all of ${suffixList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires matching class type names to end with none of [suffixes].
  HeimdallRule<HeimdallDeclaration> haveTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        suffixList.map((value) => _classShouldHaveTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'have type name ending with none of ${suffixList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldHaveTypeNameEndingWith(
  String suffix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallCondition('have type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution), (item, project) {
    final findings = item.matchesTypeNameWhere(project, (value) => value.endsWith(suffix), resolution: resolution, fromPackage: fromPackage)
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.name} should end with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallDeclaration> _classShouldNotHaveTypeNameEndingWith(
  String suffix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallCondition('not have type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution), (item, project) {
    final matches = item.matchesTypeNameWhere(project, (value) => value.endsWith(suffix), resolution: resolution, fromPackage: fromPackage);
    final location = matches ? item.sourceLocationAt(item.node.nameOffset) : null;
    final findings = location == null
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: location.line,
              column: location.column,
              message: '${item.name} has prohibited type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}
