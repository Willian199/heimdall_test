import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for member owner declaration rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberDeclaredInClassesAssignableMatchingPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes that assignable to type name matching [pattern].
  MemberPredicateBuilder areDeclaredInClassesAssignableToTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return areDeclaredInClassesThat(_classAssignableToTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `areDeclaredInClassesAssignableToTypeNameMatching`.
  MemberPredicateBuilder areNotDeclaredInClassesAssignableToTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_memberDoesNotBeDeclaredInClassesAssignableToTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members declared in classes that assignable to type name matching any value in [patterns].
  MemberPredicateBuilder areDeclaredInClassesAssignableToTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.anyOf(
        valueList.map((value) => _classAssignableToTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'assignable to type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects members declared in classes that assignable to type name matching every value in [patterns].
  MemberPredicateBuilder areDeclaredInClassesAssignableToTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        valueList.map((value) => _classAssignableToTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'assignable to type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Selects members declared in classes that assignable to type name matching none of [patterns].
  MemberPredicateBuilder areDeclaredInClassesAssignableToTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        valueList.map((value) => _classAssignableToTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'assignable to type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberDeclaredInClassesAssignableMatchingShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes that assignable to type name matching [pattern].
  HeimdallRule<HeimdallMember> beDeclaredInClassesAssignableToTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return beDeclaredInClassesThat(_classAssignableToTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `beDeclaredInClassesAssignableToTypeNameMatching`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesAssignableToTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return notBeDeclaredInClassesThat(_classAssignableToTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members to be declared in classes that assignable to type name matching any value in [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesAssignableToTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList
            .map((value) => _classAssignableToTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description:
            'be declared in classes that are assignable to type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'
                .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires members to be declared in classes that assignable to type name matching every value in [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesAssignableToTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        valueList
            .map((value) => _classAssignableToTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description:
            'be declared in classes that are assignable to type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'
                .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires members to be declared in classes that assignable to type name matching none of [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesAssignableToTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList
            .map((value) => _classAssignableToTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description:
            'be declared in classes that are assignable to type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}'
                .withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classAssignableToTypeNameMatching(
  RegExp pattern, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
}) => classAssignableToTypeNameMatching(
  pattern,
  description: 'assignable to type name matching ${pattern.displayPattern}',
  resolution: resolution,
  fromPackage: fromPackage,
);

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesAssignableToTypeNameMatching(
  RegExp pattern, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
}) {
  final classPredicate = _classAssignableToTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage);
  return HeimdallPredicate(
    'not be declared in classes assignable to type name matching ${pattern.displayPattern}'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => !classPredicate.test(item.owner, project),
  );
}
