import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for member method return type-name rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberHaveReturnTypeNameEndingWithPredicateRules on MemberPredicateBuilder {
  /// Selects members whose method return type name matches [suffix].
  MemberPredicateBuilder haveReturnTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_memberReturnTypeName(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `haveReturnTypeNameEndingWith`.
  MemberPredicateBuilder notHaveReturnTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      _memberDoesNotHaveReturnTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage),
    );
  }

  /// Selects members whose method return type name matches any value in [suffixes].
  MemberPredicateBuilder haveReturnTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map(
          (value) => _memberReturnTypeName(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have return type name ending with any of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members whose method return type name matches every value in [suffixes].
  MemberPredicateBuilder haveReturnTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map(
          (value) => _memberReturnTypeName(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have return type name ending with all of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members whose method return type name matches none of [suffixes].
  MemberPredicateBuilder haveReturnTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map(
          (value) => _memberReturnTypeName(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have return type name ending with none of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for member method return type-name rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberHaveReturnTypeNameEndingWithShouldRules on MemberShouldBuilder {
  /// Requires members to have a method return type name matching [suffix].
  HeimdallRule<HeimdallMember> haveReturnTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_memberShouldHaveReturnTypeName(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `haveReturnTypeNameEndingWith`.
  HeimdallRule<HeimdallMember> notHaveReturnTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      _memberShouldNotHaveReturnTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage),
    );
  }

  /// Requires members to have a method return type name matching any value in [suffixes].
  HeimdallRule<HeimdallMember> haveReturnTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(
          (value) => _memberShouldHaveReturnTypeName(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have return type name ending with any of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires members to have a method return type name matching every value in [suffixes].
  HeimdallRule<HeimdallMember> haveReturnTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(
          (value) => _memberShouldHaveReturnTypeName(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have return type name ending with all of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires members to have a method return type name matching none of [suffixes].
  HeimdallRule<HeimdallMember> haveReturnTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(
          (value) => _memberShouldHaveReturnTypeName(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have return type name ending with none of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberReturnTypeName(
  String suffix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'have return type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.signatureTypeMatches(
      project,
      (actual) => actual.endsWith(suffix),
      field: false,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldHaveReturnTypeName(
  String suffix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallCondition('have return type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution), (item, project) {
    final findings =
        item.signatureTypeMatches(
          project,
          (actual) => actual.endsWith(suffix),
          field: false,
          resolution: resolution,
          fromPackage: fromPackage,
        )
        ? const <HeimdallValidationInfo>[]
        : [
            HeimdallValidationInfo(
              filePath: item.sourcePath,
              line: item.line,
              message: '${item.ownerName}.${item.name} should have return type name ending with $suffix'.withPackageOrigin(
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

HeimdallCondition<HeimdallMember> _memberShouldNotHaveReturnTypeNameEndingWith(
  String suffix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return prohibitedMemberCondition(
    'have return type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.signatureTypeMatches(
      project,
      (actual) => actual.endsWith(suffix),
      field: false,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );
}

HeimdallPredicate<HeimdallMember> _memberDoesNotHaveReturnTypeNameEndingWith(
  String suffix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'not have return type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => !item.signatureTypeMatches(
      project,
      (actual) => actual.endsWith(suffix),
      field: false,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );
}
