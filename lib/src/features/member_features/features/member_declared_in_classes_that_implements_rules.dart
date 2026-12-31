import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';

/// Predicate-side DSL for member owner declaration rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension MemberDeclaredInClassesThatImplementsPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes that implement [typeName].
  MemberPredicateBuilder areDeclaredInClassesThatImplement(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return areDeclaredInClassesThat(classImplements(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `areDeclaredInClassesThatImplement`.
  MemberPredicateBuilder areNotDeclaredInClassesThatImplement(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return satisfy(_memberDoesNotBeDeclaredInClassesThatImplement(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members declared in classes that implement any type in [typeNames].
  MemberPredicateBuilder areDeclaredInClassesThatImplementAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return areDeclaredInClassesThat(
      HeimdallPredicate.anyOf(
        typeList.map((typeName) => classImplements(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement any of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects members declared in classes that implement every type in [typeNames].
  MemberPredicateBuilder areDeclaredInClassesThatImplementAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        typeList.map((typeName) => classImplements(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement all of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Selects members declared in classes that implement none of [typeNames].
  MemberPredicateBuilder areDeclaredInClassesThatImplementNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        typeList.map((typeName) => classImplements(typeName, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription('implement none of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension MemberDeclaredInClassesThatImplementsShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes that implement [typeName].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplement(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return beDeclaredInClassesThat(classImplements(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `beDeclaredInClassesThatImplement`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesThatImplement(
    String typeName, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    return notBeDeclaredInClassesThat(classImplements(typeName, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members to be declared in classes that implement any type in [typeNames].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        typeList
            .map((typeName) => classImplements(typeName, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription('be declared in classes that implement any of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Requires members to be declared in classes that implement every type in [typeNames].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        typeList
            .map((typeName) => classImplements(typeName, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription('be declared in classes that implement all of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }

  /// Requires members to be declared in classes that implement none of [typeNames].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        typeList
            .map((typeName) => classImplements(typeName, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription('be declared in classes that implement none of ${typeList.join(', ')}', resolution, fromPackage),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesThatImplement(
  String typeName, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  final classPredicate = classImplements(typeName, resolution: resolution, fromPackage: fromPackage);
  return HeimdallPredicate(
    relationshipDescription('not be declared in classes that implement $typeName', resolution, fromPackage),
    (item, project) => !classPredicate.test(item.owner, project),
  );
}
