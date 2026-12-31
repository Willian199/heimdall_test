import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/class_features/helpers/class_type_rule_helpers.dart';
import 'package:heimdall_test/src/util/extension/relationships/heimdall_declaration_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for exact class type name rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassHaveTypeNamePredicateRules on ClassPredicateBuilder {
  /// Selects declarations with exactly [name].
  ClassPredicateBuilder haveTypeName(String name, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) =>
      satisfy(_classHasTypeName(name, resolution: resolution, fromPackage: fromPackage));

  /// Selects declarations whose type name is not [name].
  ClassPredicateBuilder haveTypeNameDifferentFrom(String name, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(_classDoesNotHaveTypeName(name, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects declarations with any name in [names].
  ClassPredicateBuilder haveTypeNameEqualToAnyOf(Iterable<String> names, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallPredicate.anyOf(
        nameList.map((value) => _classHasTypeName(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'have any type name ${nameList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects declarations with every name in [names].
  ClassPredicateBuilder haveTypeNameEqualToAllOf(Iterable<String> names, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallPredicate.allOf(
        nameList.map((value) => _classHasTypeName(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'have all type names ${nameList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects declarations with none of [names].
  ClassPredicateBuilder haveTypeNameEqualToNoneOf(Iterable<String> names, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallPredicate.noneOf(
        nameList.map((value) => _classHasTypeName(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'have no type names ${nameList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for exact class type name rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension ClassHaveTypeNameShouldRules on ClassShouldBuilder {
  /// Requires matching class type names to equal [name].
  HeimdallRule<HeimdallDeclaration> haveTypeName(String name, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(_classShouldHaveTypeName(name, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching class type names to not equal [name].
  HeimdallRule<HeimdallDeclaration> haveTypeNameDifferentFrom(String name, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(_classShouldNotHaveTypeName(name, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires matching class type names to equal at least one name in [names].
  HeimdallRule<HeimdallDeclaration> haveTypeNameEqualToAnyOf(
    Iterable<String> names, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallCondition.anyOf(
        nameList.map((value) => _classShouldHaveTypeName(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'have any type name ${nameList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires matching class type names to equal every name in [names].
  HeimdallRule<HeimdallDeclaration> haveTypeNameEqualToAllOf(
    Iterable<String> names, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallCondition.allOf(
        nameList.map((value) => _classShouldHaveTypeName(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'have all type names ${nameList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires matching class type names to equal none of [names].
  HeimdallRule<HeimdallDeclaration> haveTypeNameEqualToNoneOf(
    Iterable<String> names, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final nameList = names.toNonEmptyList('names');
    return satisfy(
      HeimdallCondition.noneOf(
        nameList.map((value) => _classShouldHaveTypeName(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'have no type names ${nameList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classHasTypeName(String name, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
  return HeimdallPredicate(
    'have type name $name'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.matchesTypeNameWhere(project, (value) => value == name, resolution: resolution, fromPackage: fromPackage),
  );
}

HeimdallPredicate<HeimdallDeclaration> _classDoesNotHaveTypeName(
  String name, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'not have type name $name'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => !item.matchesTypeNameWhere(project, (value) => value == name, resolution: resolution, fromPackage: fromPackage),
  );
}

HeimdallCondition<HeimdallDeclaration> _classShouldHaveTypeName(
  String name, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return classTypeCondition(_classHasTypeName(name, resolution: resolution, fromPackage: fromPackage));
}

HeimdallCondition<HeimdallDeclaration> _classShouldNotHaveTypeName(
  String name, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return HeimdallCondition('not have type name $name'.withPackageOrigin(fromPackage, resolution: resolution), (item, project) {
    final matches = item.matchesTypeNameWhere(project, (value) => value == name, resolution: resolution, fromPackage: fromPackage);
    final location = matches ? item.sourceLocationAt(item.node.nameOffset) : null;
    final findings = location == null
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: location.line,
              column: location.column,
              message: '${item.name} has prohibited type name $name'.withPackageOrigin(fromPackage, resolution: resolution),
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}
