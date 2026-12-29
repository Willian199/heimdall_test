import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';

/// Predicate-side DSL for member owner declaration rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension MemberDeclaredInClassesThatExtendsStartingWithPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes that extend type name starting with [prefix].
  MemberPredicateBuilder areDeclaredInClassesThatExtendTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return areDeclaredInClassesThat(classExtendsTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `areDeclaredInClassesThatExtendTypeNameStartingWith`.
  MemberPredicateBuilder areNotDeclaredInClassesThatExtendTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_memberDoesNotBeDeclaredInClassesThatExtendTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members declared in classes that extend type name starting with any value in [prefixes].
  MemberPredicateBuilder areDeclaredInClassesThatExtendTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.anyOf(
        valueList.map((value) => classExtendsTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('extend type name starting with any of ${valueList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects members declared in classes that extend type name starting with every value in [prefixes].
  MemberPredicateBuilder areDeclaredInClassesThatExtendTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        valueList.map((value) => classExtendsTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('extend type name starting with all of ${valueList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects members declared in classes that extend type name starting with none of [prefixes].
  MemberPredicateBuilder areDeclaredInClassesThatExtendTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        valueList.map((value) => classExtendsTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('extend type name starting with none of ${valueList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension MemberDeclaredInClassesThatExtendsStartingWithShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes that extend type name starting with [prefix].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return beDeclaredInClassesThat(classExtendsTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `beDeclaredInClassesThatExtendTypeNameStartingWith`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesThatExtendTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return notBeDeclaredInClassesThat(classExtendsTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members to be declared in classes that extend type name starting with any value in [prefixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList
            .map((value) => classExtendsTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that extend type name starting with any of ${valueList.join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Requires members to be declared in classes that extend type name starting with every value in [prefixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.allOf(
        valueList
            .map((value) => classExtendsTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that extend type name starting with all of ${valueList.join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Requires members to be declared in classes that extend type name starting with none of [prefixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList
            .map((value) => classExtendsTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that extend type name starting with none of ${valueList.join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesThatExtendTypeNameStartingWith(
  String prefix, {
  required TypeResolution resolution,
  required String? fromPackage,
}) {
  final classPredicate = classExtendsTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage);
  return HeimdallPredicate(
    relationshipDescription('not be declared in classes that extend type name starting with $prefix', resolution, fromPackage),
    (item, project) => !classPredicate.test(item.owner, project),
  );
}
