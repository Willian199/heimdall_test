import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';

/// Predicate-side DSL for member owner declaration rules.
extension MemberDeclaredInClassesThatHaveMixinPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes that mix in [typeName].
  MemberPredicateBuilder areDeclaredInClassesThatApplyMixin(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
    return areDeclaredInClassesThat(classMixesIn(typeName, resolution: resolution));
  }

  /// Selects members that do not satisfy `areDeclaredInClassesThatApplyMixin`.
  MemberPredicateBuilder areNotDeclaredInClassesThatApplyMixin(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
    return satisfy(_memberDoesNotBeDeclaredInClassesThatHaveMixin(typeName, resolution: resolution));
  }

  /// Selects members declared in classes that mix in any type in [typeNames].
  MemberPredicateBuilder areDeclaredInClassesThatApplyMixinAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return areDeclaredInClassesThat(
      HeimdallPredicate.anyOf(
        typeList.map((typeName) => classMixesIn(typeName, resolution: resolution)),
        description: 'mixin any of ${typeList.join(', ')}',
      ),
    );
  }

  /// Selects members declared in classes that mix in every type in [typeNames].
  MemberPredicateBuilder areDeclaredInClassesThatApplyMixinAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        typeList.map((typeName) => classMixesIn(typeName, resolution: resolution)),
        description: 'mixin all of ${typeList.join(', ')}',
      ),
    );
  }

  /// Selects members declared in classes that mix in none of [typeNames].
  MemberPredicateBuilder areDeclaredInClassesThatApplyMixinNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        typeList.map((typeName) => classMixesIn(typeName, resolution: resolution)),
        description: 'mixin none of ${typeList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
extension MemberDeclaredInClassesThatHaveMixinShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes that mix in [typeName].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatApplyMixin(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
    return beDeclaredInClassesThat(classMixesIn(typeName, resolution: resolution));
  }

  /// Requires members not to satisfy `beDeclaredInClassesThatApplyMixin`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesThatApplyMixin(String typeName, {TypeResolution resolution = TypeResolution.direct}) {
    return notBeDeclaredInClassesThat(classMixesIn(typeName, resolution: resolution));
  }

  /// Requires members to be declared in classes that mix in any type in [typeNames].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatApplyMixinAnyOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.anyOf(
        typeList.map((typeName) => classMixesIn(typeName, resolution: resolution)).map(memberShouldBeDeclaredInClassesThat),
        description: 'be declared in classes that mix in any of ${typeList.join(', ')}',
      ),
    );
  }

  /// Requires members to be declared in classes that mix in every type in [typeNames].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatApplyMixinAllOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.allOf(
        typeList.map((typeName) => classMixesIn(typeName, resolution: resolution)).map(memberShouldBeDeclaredInClassesThat),
        description: 'be declared in classes that mix in all of ${typeList.join(', ')}',
      ),
    );
  }

  /// Requires members to be declared in classes that mix in none of [typeNames].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatApplyMixinNoneOf(
    Iterable<String> typeNames, {
    TypeResolution resolution = TypeResolution.direct,
  }) {
    final typeList = typeNames.toNonEmptyList('typeNames');
    return satisfy(
      HeimdallCondition.noneOf(
        typeList.map((typeName) => classMixesIn(typeName, resolution: resolution)).map(memberShouldBeDeclaredInClassesThat),
        description: 'be declared in classes that mix in none of ${typeList.join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesThatHaveMixin(
  String typeName, {
  TypeResolution resolution = TypeResolution.direct,
}) {
  final classPredicate = classMixesIn(typeName, resolution: resolution);
  return HeimdallPredicate(
    'not be declared in classes that have mixin $typeName',
    (item, project) => !classPredicate.test(item.owner, project),
  );
}
