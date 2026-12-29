import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';

/// Predicate-side DSL for member owner declaration rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension MemberDeclaredInClassesThatHaveMixinPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes that mix in [typeName].
  MemberPredicateBuilder areDeclaredInClassesThatApplyMixin(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return areDeclaredInClassesThat(classMixesIn(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `areDeclaredInClassesThatApplyMixin`.
  MemberPredicateBuilder areNotDeclaredInClassesThatApplyMixin(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(_memberDoesNotBeDeclaredInClassesThatHaveMixin(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members declared in classes that mix in any type in [typeNames].
  MemberPredicateBuilder areDeclaredInClassesThatApplyMixinAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return areDeclaredInClassesThat(
      HeimdallPredicate.anyOf(
        typeList.map((typeName) => classMixesIn(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('mixin any of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects members declared in classes that mix in every type in [typeNames].
  MemberPredicateBuilder areDeclaredInClassesThatApplyMixinAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        typeList.map((typeName) => classMixesIn(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('mixin all of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects members declared in classes that mix in none of [typeNames].
  MemberPredicateBuilder areDeclaredInClassesThatApplyMixinNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        typeList.map((typeName) => classMixesIn(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('mixin none of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension MemberDeclaredInClassesThatHaveMixinShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes that mix in [typeName].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatApplyMixin(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return beDeclaredInClassesThat(classMixesIn(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `beDeclaredInClassesThatApplyMixin`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesThatApplyMixin(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return notBeDeclaredInClassesThat(classMixesIn(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members to be declared in classes that mix in any type in [typeNames].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatApplyMixinAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        typeList.map((typeName) => classMixesIn(typeName, resolution: resolution, fromPackage: fromPackage)).map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription('be declared in classes that mix in any of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Requires members to be declared in classes that mix in every type in [typeNames].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatApplyMixinAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        typeList.map((typeName) => classMixesIn(typeName, resolution: resolution, fromPackage: fromPackage)).map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription('be declared in classes that mix in all of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Requires members to be declared in classes that mix in none of [typeNames].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatApplyMixinNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        typeList.map((typeName) => classMixesIn(typeName, resolution: resolution, fromPackage: fromPackage)).map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription('be declared in classes that mix in none of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesThatHaveMixin(
  String typeName, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  final classPredicate = classMixesIn(typeName, resolution: resolution, fromPackage: fromPackage);
  return HeimdallPredicate(
    relationshipDescription('not be declared in classes that have mixin $typeName', resolution, fromPackage),
    (item, project) => !classPredicate.test(item.owner, project),
  );
}
