import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/util/extension/relationships/heimdall_declaration_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for class type name prefix rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassHaveTypeNameStartingWithPredicateRules on ClassPredicateBuilder {
  /// Selects declarations whose names start with [prefix].
  ClassPredicateBuilder haveTypeNameStartingWith(String prefix, {TypeResolution resolution = TypeResolution.textual, String? fromPackage}) {
    return satisfy(
      HeimdallPredicate(
        'have type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
        (item, project) => item.matchesTypeNameWhere(project, (value) => value.startsWith(prefix), resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects declarations whose names do not start with [prefix].
  ClassPredicateBuilder notHaveTypeNameStartingWith(String prefix, {TypeResolution resolution = TypeResolution.textual, String? fromPackage}) {
    return satisfy(
      HeimdallPredicate(
        'not have type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
        (item, project) => !item.matchesTypeNameWhere(project, (value) => value.startsWith(prefix), resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects declarations whose names start with at least one prefix in [prefixes].
  ClassPredicateBuilder haveTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        prefixList.map(
          (prefix) => HeimdallPredicate<HeimdallDeclaration>(
            'have type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
            (item, project) =>
                item.matchesTypeNameWhere(project, (value) => value.startsWith(prefix), resolution: resolution, fromPackage: fromPackage),
          ),
        ),
        description: 'have type name starting with any of ${prefixList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects declarations whose names start with every prefix in [prefixes].
  ClassPredicateBuilder haveTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.allOf(
        prefixList.map(
          (prefix) => HeimdallPredicate<HeimdallDeclaration>(
            'have type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
            (item, project) =>
                item.matchesTypeNameWhere(project, (value) => value.startsWith(prefix), resolution: resolution, fromPackage: fromPackage),
          ),
        ),
        description: 'have type name starting with all of ${prefixList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects declarations whose names start with none of [prefixes].
  ClassPredicateBuilder haveTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        prefixList.map(
          (prefix) => HeimdallPredicate<HeimdallDeclaration>(
            'have type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
            (item, project) =>
                item.matchesTypeNameWhere(project, (value) => value.startsWith(prefix), resolution: resolution, fromPackage: fromPackage),
          ),
        ),
        description: 'have type name starting with none of ${prefixList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for class type name prefix rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassHaveTypeNameStartingWithShouldRules on ClassShouldBuilder {
  /// Requires matching class type names to start with [prefix].
  HeimdallRule<HeimdallDeclaration> haveTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_classShouldHaveTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching class type names to not start with [prefix].
  HeimdallRule<HeimdallDeclaration> notHaveTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_classShouldNotHaveTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching class type names to start with at least one prefix in [prefixes].
  HeimdallRule<HeimdallDeclaration> haveTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.anyOf(
        prefixList.map((value) => _classShouldHaveTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'have type name starting with any of ${prefixList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires matching class type names to start with every prefix in [prefixes].
  HeimdallRule<HeimdallDeclaration> haveTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.allOf(
        prefixList.map((value) => _classShouldHaveTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'have type name starting with all of ${prefixList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires matching class type names to start with none of [prefixes].
  HeimdallRule<HeimdallDeclaration> haveTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final prefixList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.noneOf(
        prefixList.map((value) => _classShouldHaveTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'have type name starting with none of ${prefixList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallCondition<HeimdallDeclaration> _classShouldHaveTypeNameStartingWith(
  String prefix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallCondition('have type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution), (item, project) {
    final findings = item.matchesTypeNameWhere(project, (value) => value.startsWith(prefix), resolution: resolution, fromPackage: fromPackage)
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.name} should start with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallDeclaration> _classShouldNotHaveTypeNameStartingWith(
  String prefix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallCondition('not have type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution), (item, project) {
    final matches = item.matchesTypeNameWhere(project, (value) => value.startsWith(prefix), resolution: resolution, fromPackage: fromPackage);
    final location = matches ? item.sourceLocationAt(item.node.nameOffset) : null;
    final findings = location == null
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: location.line,
              column: location.column,
              message: '${item.name} has prohibited type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}
