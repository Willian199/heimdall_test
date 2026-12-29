import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';

/// Predicate-side DSL for member owner declaration rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension MemberDeclaredInClassesThatHaveMixinEndingWithPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes that mix in a type whose name ends with [suffix].
  MemberPredicateBuilder areDeclaredInClassesThatApplyMixinTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return areDeclaredInClassesThat(classMixesInTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `areDeclaredInClassesThatApplyMixinTypeNameEndingWith`.
  MemberPredicateBuilder areNotDeclaredInClassesThatApplyMixinTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_memberDoesNotBeDeclaredInClassesThatHaveMixinTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members declared in classes that mix in a type name ending with any suffix in [suffixes].
  MemberPredicateBuilder areDeclaredInClassesThatApplyMixinTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.anyOf(
        suffixList.map((value) => classMixesInTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('mixin type name ending with any of ${suffixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects members declared in classes that mix in type names ending with every suffix in [suffixes].
  MemberPredicateBuilder areDeclaredInClassesThatApplyMixinTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        suffixList.map((value) => classMixesInTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('mixin type names ending with all of ${suffixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects members declared in classes that mix in no type name ending with [suffixes].
  MemberPredicateBuilder areDeclaredInClassesThatApplyMixinTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        suffixList.map((value) => classMixesInTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('mixin type name ending with none of ${suffixList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension MemberDeclaredInClassesThatHaveMixinEndingWithShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes that mix in a type whose name ends with [suffix].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatApplyMixinTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return beDeclaredInClassesThat(classMixesInTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `beDeclaredInClassesThatApplyMixinTypeNameEndingWith`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesThatApplyMixinTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return notBeDeclaredInClassesThat(classMixesInTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members to be declared in classes that mix in a type name ending with any suffix in [suffixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatApplyMixinTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        suffixList
            .map((value) => classMixesInTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that mix in a type with name ending with any of ${suffixList.join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Requires members to be declared in classes that mix in type names ending with every suffix in [suffixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatApplyMixinTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        suffixList
            .map((value) => classMixesInTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that mix in a type with name ending with all of ${suffixList.join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Requires members to be declared in classes that mix in no type name ending with [suffixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatApplyMixinTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final suffixList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        suffixList
            .map((value) => classMixesInTypeNameEndingWith(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that mix in a type with name ending with none of ${suffixList.join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesThatHaveMixinTypeNameEndingWith(
  String suffix, {
  required TypeResolution resolution,
  required String? fromPackage,
}) {
  final classPredicate = classMixesInTypeNameEndingWith(suffix, resolution: resolution, fromPackage: fromPackage);
  return HeimdallPredicate(
    relationshipDescription('not be declared in classes that have mixin type name ending with $suffix', resolution, fromPackage),
    (item, project) => !classPredicate.test(item.owner, project),
  );
}
