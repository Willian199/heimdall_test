import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';

/// Predicate-side DSL for member owner declaration rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension MemberDeclaredInClassesThatExtendsPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes that extend [typeName].
  MemberPredicateBuilder areDeclaredInClassesThatExtend(String typeName, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return areDeclaredInClassesThat(classExtends(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `areDeclaredInClassesThatExtend`.
  MemberPredicateBuilder areNotDeclaredInClassesThatExtend(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(_memberDoesNotBeDeclaredInClassesThatExtend(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members declared in classes that extend any type in [typeNames].
  MemberPredicateBuilder areDeclaredInClassesThatExtendAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return areDeclaredInClassesThat(
      HeimdallPredicate.anyOf(
        typeList.map((typeName) => classExtends(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('extend any of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects members declared in classes that extend every type in [typeNames].
  MemberPredicateBuilder areDeclaredInClassesThatExtendAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        typeList.map((typeName) => classExtends(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('extend all of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects members declared in classes that extend none of [typeNames].
  MemberPredicateBuilder areDeclaredInClassesThatExtendNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        typeList.map((typeName) => classExtends(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('extend none of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension MemberDeclaredInClassesThatExtendsShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes that extend [typeName].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtend(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return beDeclaredInClassesThat(classExtends(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `beDeclaredInClassesThatExtend`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesThatExtend(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return notBeDeclaredInClassesThat(classExtends(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members to be declared in classes that extend any type in [typeNames].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        typeList.map((typeName) => classExtends(typeName, resolution: resolution, fromPackage: fromPackage)).map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription('be declared in classes that extend any of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Requires members to be declared in classes that extend every type in [typeNames].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        typeList.map((typeName) => classExtends(typeName, resolution: resolution, fromPackage: fromPackage)).map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription('be declared in classes that extend all of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Requires members to be declared in classes that extend none of [typeNames].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        typeList.map((typeName) => classExtends(typeName, resolution: resolution, fromPackage: fromPackage)).map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription('be declared in classes that extend none of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesThatExtend(
  String typeName, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  final classPredicate = classExtends(typeName, resolution: resolution, fromPackage: fromPackage);
  return HeimdallPredicate(
    relationshipDescription('not be declared in classes that extend $typeName', resolution, fromPackage),
    (item, project) => !classPredicate.test(item.owner, project),
  );
}
