import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';

/// Predicate-side DSL for member owner declaration rules.
extension MemberDeclaredInClassesThatImplementsPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes that implement [typeName].
  MemberPredicateBuilder areDeclaredInClassesThatImplement(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
    return areDeclaredInClassesThat(classImplements(typeName, resolution: resolution));
  }

  /// Selects members that do not satisfy `areDeclaredInClassesThatImplement`.
  MemberPredicateBuilder areNotDeclaredInClassesThatImplement(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
    return satisfy(_memberDoesNotBeDeclaredInClassesThatImplement(typeName, resolution: resolution));
  }

  /// Selects members declared in classes that implement any type in [typeNames].
  MemberPredicateBuilder areDeclaredInClassesThatImplementAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return areDeclaredInClassesThat(
      HeimdallPredicate.anyOf(
        typeList.map((typeName) => classImplements(typeName, resolution: resolution)),
        description: 'implement any of ${typeList.join(', ')}',
      ),
    );
  }

  /// Selects members declared in classes that implement every type in [typeNames].
  MemberPredicateBuilder areDeclaredInClassesThatImplementAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        typeList.map((typeName) => classImplements(typeName, resolution: resolution)),
        description: 'implement all of ${typeList.join(', ')}',
      ),
    );
  }

  /// Selects members declared in classes that implement none of [typeNames].
  MemberPredicateBuilder areDeclaredInClassesThatImplementNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        typeList.map((typeName) => classImplements(typeName, resolution: resolution)),
        description: 'implement none of ${typeList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
extension MemberDeclaredInClassesThatImplementsShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes that implement [typeName].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplement(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
    return beDeclaredInClassesThat(classImplements(typeName, resolution: resolution));
  }

  /// Requires members not to satisfy `beDeclaredInClassesThatImplement`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesThatImplement(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
    return notBeDeclaredInClassesThat(classImplements(typeName, resolution: resolution));
  }

  /// Requires members to be declared in classes that implement any type in [typeNames].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        typeList.map((typeName) => classImplements(typeName, resolution: resolution)).map(memberShouldBeDeclaredInClassesThat),
        description: 'be declared in classes that implement any of ${typeList.join(', ')}',
      ),
    );
  }

  /// Requires members to be declared in classes that implement every type in [typeNames].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        typeList.map((typeName) => classImplements(typeName, resolution: resolution)).map(memberShouldBeDeclaredInClassesThat),
        description: 'be declared in classes that implement all of ${typeList.join(', ')}',
      ),
    );
  }

  /// Requires members to be declared in classes that implement none of [typeNames].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatImplementNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        typeList.map((typeName) => classImplements(typeName, resolution: resolution)).map(memberShouldBeDeclaredInClassesThat),
        description: 'be declared in classes that implement none of ${typeList.join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesThatImplement(
  String typeName, {
  TypeResolution resolution = TypeResolution.direct,
}) {
  final classPredicate = classImplements(typeName, resolution: resolution);
  return HeimdallPredicate(
    'not be declared in classes that implement $typeName',
    (item, project) => !classPredicate.test(item.owner, project),
  );
}
