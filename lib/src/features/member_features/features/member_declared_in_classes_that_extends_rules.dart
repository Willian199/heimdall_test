import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';

/// Predicate-side DSL for member owner declaration rules.
extension MemberDeclaredInClassesThatExtendsPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes that extend [typeName].
  MemberPredicateBuilder areDeclaredInClassesThatExtend(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
    return areDeclaredInClassesThat(classExtends(typeName, resolution: resolution));
  }

  /// Selects members that do not satisfy `areDeclaredInClassesThatExtend`.
  MemberPredicateBuilder areNotDeclaredInClassesThatExtend(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
    return satisfy(_memberDoesNotBeDeclaredInClassesThatExtend(typeName, resolution: resolution));
  }

  /// Selects members declared in classes that extend any type in [typeNames].
  MemberPredicateBuilder areDeclaredInClassesThatExtendAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return areDeclaredInClassesThat(
      HeimdallPredicate.anyOf(
        typeList.map((typeName) => classExtends(typeName, resolution: resolution)),
        description: 'extend any of ${typeList.join(', ')}',
      ),
    );
  }

  /// Selects members declared in classes that extend every type in [typeNames].
  MemberPredicateBuilder areDeclaredInClassesThatExtendAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        typeList.map((typeName) => classExtends(typeName, resolution: resolution)),
        description: 'extend all of ${typeList.join(', ')}',
      ),
    );
  }

  /// Selects members declared in classes that extend none of [typeNames].
  MemberPredicateBuilder areDeclaredInClassesThatExtendNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        typeList.map((typeName) => classExtends(typeName, resolution: resolution)),
        description: 'extend none of ${typeList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
extension MemberDeclaredInClassesThatExtendsShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes that extend [typeName].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtend(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
    return beDeclaredInClassesThat(classExtends(typeName, resolution: resolution));
  }

  /// Requires members not to satisfy `beDeclaredInClassesThatExtend`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesThatExtend(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
    return notBeDeclaredInClassesThat(classExtends(typeName, resolution: resolution));
  }

  /// Requires members to be declared in classes that extend any type in [typeNames].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        typeList.map((typeName) => classExtends(typeName, resolution: resolution)).map(memberShouldBeDeclaredInClassesThat),
        description: 'be declared in classes that extend any of ${typeList.join(', ')}',
      ),
    );
  }

  /// Requires members to be declared in classes that extend every type in [typeNames].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        typeList.map((typeName) => classExtends(typeName, resolution: resolution)).map(memberShouldBeDeclaredInClassesThat),
        description: 'be declared in classes that extend all of ${typeList.join(', ')}',
      ),
    );
  }

  /// Requires members to be declared in classes that extend none of [typeNames].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatExtendNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        typeList.map((typeName) => classExtends(typeName, resolution: resolution)).map(memberShouldBeDeclaredInClassesThat),
        description: 'be declared in classes that extend none of ${typeList.join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesThatExtend(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
  final classPredicate = classExtends(typeName, resolution: resolution);
  return HeimdallPredicate(
    'not be declared in classes that extend $typeName',
    (item, project) => !classPredicate.test(item.owner, project),
  );
}
