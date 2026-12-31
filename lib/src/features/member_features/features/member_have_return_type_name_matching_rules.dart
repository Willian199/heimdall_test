import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for member method return type-name rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberHaveReturnTypeNameMatchingPredicateRules on MemberPredicateBuilder {
  /// Selects members whose method return type name matches [pattern].
  MemberPredicateBuilder haveReturnTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_memberReturnTypeName(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `haveReturnTypeNameMatching`.
  MemberPredicateBuilder notHaveReturnTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      _memberDoesNotHaveReturnTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage),
    );
  }

  /// Selects members whose method return type name matches any value in [patterns].
  MemberPredicateBuilder haveReturnTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map(
          (value) => _memberReturnTypeName(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have return type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects members whose method return type name matches every value in [patterns].
  MemberPredicateBuilder haveReturnTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map(
          (value) => _memberReturnTypeName(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have return type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects members whose method return type name matches none of [patterns].
  MemberPredicateBuilder haveReturnTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map(
          (value) => _memberReturnTypeName(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have return type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

/// Condition-side DSL for member method return type-name rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberHaveReturnTypeNameMatchingShouldRules on MemberShouldBuilder {
  /// Requires members to have a method return type name matching [pattern].
  HeimdallRule<HeimdallMember> haveReturnTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_memberShouldHaveReturnTypeName(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `haveReturnTypeNameMatching`.
  HeimdallRule<HeimdallMember> notHaveReturnTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      _memberShouldNotHaveReturnTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage),
    );
  }

  /// Requires members to have a method return type name matching any value in [patterns].
  HeimdallRule<HeimdallMember> haveReturnTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map(
          (value) => _memberShouldHaveReturnTypeName(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have return type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires members to have a method return type name matching every value in [patterns].
  HeimdallRule<HeimdallMember> haveReturnTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map(
          (value) => _memberShouldHaveReturnTypeName(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have return type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires members to have a method return type name matching none of [patterns].
  HeimdallRule<HeimdallMember> haveReturnTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map(
          (value) => _memberShouldHaveReturnTypeName(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have return type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberReturnTypeName(
  RegExp pattern, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'have return type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.signatureTypeMatches(
      project,
      (actual) => pattern.hasMatch(actual),
      field: false,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldHaveReturnTypeName(
  RegExp pattern, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallCondition('have return type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution), (
    item,
    project,
  ) {
    final matches = item.signatureTypeMatches(
      project,
      (actual) => pattern.hasMatch(actual),
      field: false,
      resolution: resolution,
      fromPackage: fromPackage,
    );
    final location = item.location;
    final findings = [
      if (matches)
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: item.line,
          column: location.columnNumber,
          message: '${item.ownerName}.${item.name} has return type name matching ${pattern.displayPattern}'.withPackageOrigin(
            fromPackage,
            resolution: resolution,
          ),
        )
      else
        HeimdallValidationInfo(
          filePath: item.sourcePath,
          line: item.line,
          message: '${item.ownerName}.${item.name} should have return type name matching ${pattern.displayPattern}'.withPackageOrigin(
            fromPackage,
            resolution: resolution,
          ),
        ),
    ];

    return HeimdallFindings(
      subject: item,
      passed: matches,
      findings: findings,
    );
  });
}

HeimdallCondition<HeimdallMember> _memberShouldNotHaveReturnTypeNameMatching(
  RegExp pattern, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return prohibitedMemberCondition(
    'have return type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.signatureTypeMatches(
      project,
      (actual) => pattern.hasMatch(actual),
      field: false,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );
}

HeimdallPredicate<HeimdallMember> _memberDoesNotHaveReturnTypeNameMatching(
  RegExp pattern, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'not have return type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => !item.signatureTypeMatches(
      project,
      (actual) => pattern.hasMatch(actual),
      field: false,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );
}
