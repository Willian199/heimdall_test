import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for member method return type-name rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberHaveReturnTypeNameStartingWithPredicateRules on MemberPredicateBuilder {
  /// Selects members whose method return type name matches [prefix].
  MemberPredicateBuilder haveReturnTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_memberReturnTypeName(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `haveReturnTypeNameStartingWith`.
  MemberPredicateBuilder notHaveReturnTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      _memberDoesNotHaveReturnTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage),
    );
  }

  /// Selects members whose method return type name matches any value in [prefixes].
  MemberPredicateBuilder haveReturnTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map(
          (value) => _memberReturnTypeName(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have return type name starting with any of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members whose method return type name matches every value in [prefixes].
  MemberPredicateBuilder haveReturnTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map(
          (value) => _memberReturnTypeName(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have return type name starting with all of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members whose method return type name matches none of [prefixes].
  MemberPredicateBuilder haveReturnTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map(
          (value) => _memberReturnTypeName(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have return type name starting with none of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for member method return type-name rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberHaveReturnTypeNameStartingWithShouldRules on MemberShouldBuilder {
  /// Requires members to have a method return type name matching [prefix].
  HeimdallRule<HeimdallMember> haveReturnTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_memberShouldHaveReturnTypeName(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `haveReturnTypeNameStartingWith`.
  HeimdallRule<HeimdallMember> notHaveReturnTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      _memberShouldNotHaveReturnTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage),
    );
  }

  /// Requires members to have a method return type name matching any value in [prefixes].
  HeimdallRule<HeimdallMember> haveReturnTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(
          (value) => _memberShouldHaveReturnTypeName(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have return type name starting with any of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires members to have a method return type name matching every value in [prefixes].
  HeimdallRule<HeimdallMember> haveReturnTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(
          (value) => _memberShouldHaveReturnTypeName(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have return type name starting with all of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires members to have a method return type name matching none of [prefixes].
  HeimdallRule<HeimdallMember> haveReturnTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(
          (value) => _memberShouldHaveReturnTypeName(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have return type name starting with none of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberReturnTypeName(
  String prefix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'have return type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.signatureTypeMatches(
      project,
      (actual) => actual.startsWith(prefix),
      field: false,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldHaveReturnTypeName(
  String prefix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallCondition('have return type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution), (item, project) {
    final findings =
        item.signatureTypeMatches(
          project,
          (actual) => actual.startsWith(prefix),
          field: false,
          resolution: resolution,
          fromPackage: fromPackage,
        )
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.ownerName}.${item.name} should have return type name starting with $prefix'.withPackageOrigin(
                fromPackage,
                resolution: resolution,
              ),
            ),
          ];
    return HeimdallFindings(
      subject: item,
      passed: findings.isEmpty,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallMember> _memberShouldNotHaveReturnTypeNameStartingWith(
  String prefix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return prohibitedMemberCondition(
    'have return type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.signatureTypeMatches(
      project,
      (actual) => actual.startsWith(prefix),
      field: false,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );
}

HeimdallPredicate<HeimdallMember> _memberDoesNotHaveReturnTypeNameStartingWith(
  String prefix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'not have return type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => !item.signatureTypeMatches(
      project,
      (actual) => actual.startsWith(prefix),
      field: false,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );
}
