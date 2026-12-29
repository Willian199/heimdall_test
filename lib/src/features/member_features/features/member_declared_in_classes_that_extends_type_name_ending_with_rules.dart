import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';

/// Predicate-side DSL for member owner declaration rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension MemberDeclaredInClassesThatExtendsEndingWithPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes that extend a type whose name ends with [suffix].
  MemberPredicateBuilder areDeclaredInClassesThatExtendTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return areDeclaredInClassesThat(classExtendsTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `areDeclaredInClassesThatExtendTypeNameEndingWith`.
  MemberPredicateBuilder areNotDeclaredInClassesThatExtendTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_memberDoesNotBeDeclaredInClassesThatExtendTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members declared in classes that extend a type name ending with any suffix in [suffixes].
  MemberPredicateBuilder areDeclaredInClassesThatExtendTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.anyOf(
        suffixList.map((value) => classExtendsTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('extend type name ending with any of ${suffixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects members declared in classes that extend type names ending with every suffix in [suffixes].
  MemberPredicateBuilder areDeclaredInClassesThatExtendTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        suffixList.map((value) => classExtendsTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('extend type names ending with all of ${suffixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects members declared in classes that extend no type name ending with [suffixes].
  MemberPredicateBuilder areDeclaredInClassesThatExtendTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        suffixList.map((value) => classExtendsTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('extend type name ending with none of ${suffixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension MemberDeclaredInClassesThatExtendsEndingWithShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes that extend a type whose name ends with [suffix].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return beDeclaredInClassesThat(classExtendsTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `beDeclaredInClassesThatExtendTypeNameEndingWith`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesThatExtendTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return notBeDeclaredInClassesThat(classExtendsTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members to be declared in classes that extend a type name ending with any suffix in [suffixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        suffixList
            .map((value) => classExtendsTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that extend type name ending with any of ${suffixList.join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Requires members to be declared in classes that extend type names ending with every suffix in [suffixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        suffixList
            .map((value) => classExtendsTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that extend type name ending with all of ${suffixList.join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Requires members to be declared in classes that extend no type name ending with [suffixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        suffixList
            .map((value) => classExtendsTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that extend type name ending with none of ${suffixList.join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesThatExtendTypeNameEndingWith(
  String suffix, {
  required TypeResolution resolution,
  required String? fromPackage,
}) {
  final classPredicate = classExtendsTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage);
  return HeimdallPredicate(
    relationshipDescription('not be declared in classes that extend type name ending with $suffix', resolution, fromPackage),
    (item, project) => !classPredicate.test(item.owner, project),
  );
}
