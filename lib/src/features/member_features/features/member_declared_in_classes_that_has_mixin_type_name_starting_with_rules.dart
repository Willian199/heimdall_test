import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';

/// Predicate-side DSL for member owner declaration rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension MemberDeclaredInClassesThatHaveMixinStartingWithPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes that mixin type name starting with [prefix].
  MemberPredicateBuilder areDeclaredInClassesThatApplyMixinTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return areDeclaredInClassesThat(classMixesInTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `areDeclaredInClassesThatApplyMixinTypeNameStartingWith`.
  MemberPredicateBuilder areNotDeclaredInClassesThatApplyMixinTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_memberDoesNotBeDeclaredInClassesThatHaveMixinTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members declared in classes that mixin type name starting with any value in [prefixes].
  MemberPredicateBuilder areDeclaredInClassesThatApplyMixinTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.anyOf(
        valueList.map((value) => classMixesInTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('mixin type name starting with any of ${valueList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects members declared in classes that mixin type name starting with every value in [prefixes].
  MemberPredicateBuilder areDeclaredInClassesThatApplyMixinTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        valueList.map((value) => classMixesInTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('mixin type name starting with all of ${valueList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects members declared in classes that mixin type name starting with none of [prefixes].
  MemberPredicateBuilder areDeclaredInClassesThatApplyMixinTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        valueList.map((value) => classMixesInTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('mixin type name starting with none of ${valueList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension MemberDeclaredInClassesThatHaveMixinStartingWithShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes that mixin type name starting with [prefix].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatApplyMixinTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return beDeclaredInClassesThat(classMixesInTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `beDeclaredInClassesThatApplyMixinTypeNameStartingWith`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesThatApplyMixinTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return notBeDeclaredInClassesThat(classMixesInTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members to be declared in classes that mixin type name starting with any value in [prefixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatApplyMixinTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList
            .map((value) => classMixesInTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that mix in a type with name starting with any of ${valueList.join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Requires members to be declared in classes that mixin type name starting with every value in [prefixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatApplyMixinTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.allOf(
        valueList
            .map((value) => classMixesInTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that mix in a type with name starting with all of ${valueList.join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Requires members to be declared in classes that mixin type name starting with none of [prefixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatApplyMixinTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList
            .map((value) => classMixesInTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that mix in a type with name starting with none of ${valueList.join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesThatHaveMixinTypeNameStartingWith(
  String prefix, {
  required TypeResolution resolution,
  required String? fromPackage,
}) {
  final classPredicate = classMixesInTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage);
  return HeimdallPredicate(
    relationshipDescription('not be declared in classes that have mixin type name starting with $prefix', resolution, fromPackage),
    (item, project) => !classPredicate.test(item.owner, project),
  );
}
