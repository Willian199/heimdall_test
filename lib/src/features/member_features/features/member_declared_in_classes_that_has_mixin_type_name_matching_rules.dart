import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';

/// Predicate-side DSL for member owner declaration rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension MemberDeclaredInClassesThatHaveMixinMatchingPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes that mixin type name matching [pattern].
  MemberPredicateBuilder areDeclaredInClassesThatApplyMixinTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return areDeclaredInClassesThat(_classMixesInTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `areDeclaredInClassesThatApplyMixinTypeNameMatching`.
  MemberPredicateBuilder areNotDeclaredInClassesThatApplyMixinTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_memberDoesNotBeDeclaredInClassesThatHaveMixinTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members declared in classes that mixin type name matching any value in [patterns].
  MemberPredicateBuilder areDeclaredInClassesThatApplyMixinTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.anyOf(
        valueList.map((value) => _classMixesInTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'mixin type name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Selects members declared in classes that mixin type name matching every value in [patterns].
  MemberPredicateBuilder areDeclaredInClassesThatApplyMixinTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        valueList.map((value) => _classMixesInTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'mixin type name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Selects members declared in classes that mixin type name matching none of [patterns].
  MemberPredicateBuilder areDeclaredInClassesThatApplyMixinTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        valueList.map((value) => _classMixesInTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage)),
        description: relationshipDescription(
          'mixin type name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
/// Use [TypeResolution.textual] for the written clause alone. In resolved
/// modes, `fromPackage` restricts the matched declaration's package.
extension MemberDeclaredInClassesThatHaveMixinMatchingShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes that mixin type name matching [pattern].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatApplyMixinTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return beDeclaredInClassesThat(_classMixesInTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `beDeclaredInClassesThatApplyMixinTypeNameMatching`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesThatApplyMixinTypeNameMatching(
    RegExp pattern, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return notBeDeclaredInClassesThat(_classMixesInTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members to be declared in classes that mixin type name matching any value in [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatApplyMixinTypeNameMatchingAnyOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList
            .map((value) => _classMixesInTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that mix in a type with name matching any of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Requires members to be declared in classes that mixin type name matching every value in [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatApplyMixinTypeNameMatchingAllOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.allOf(
        valueList
            .map((value) => _classMixesInTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that mix in a type with name matching all of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }

  /// Requires members to be declared in classes that mixin type name matching none of [patterns].
  HeimdallRule<HeimdallMember> beDeclaredInClassesThatApplyMixinTypeNameMatchingNoneOf(
    Iterable<RegExp> patterns, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = patterns.toNonEmptyList('patterns');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList
            .map((value) => _classMixesInTypeNameMatching(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: relationshipDescription(
          'be declared in classes that mix in a type with name matching none of ${valueList.map((pattern) => pattern.displayPattern).join(', ')}',
          resolution,
          fromPackage,
        ),
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classMixesInTypeNameMatching(
  RegExp pattern, {
  required TypeResolution resolution,
  required String? fromPackage,
}) => classMixesInTypeNameMatching(
  pattern,
  resolution: resolution,
  fromPackage: fromPackage,
  description: 'mixin type name matching ${pattern.displayPattern}',
);

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesThatHaveMixinTypeNameMatching(
  RegExp pattern, {
  required TypeResolution resolution,
  required String? fromPackage,
}) {
  final classPredicate = _classMixesInTypeNameMatching(pattern, resolution: resolution, fromPackage: fromPackage);
  return HeimdallPredicate(
    relationshipDescription('not be declared in classes that have mixin type name matching ${pattern.displayPattern}', resolution, fromPackage),
    (item, project) => !classPredicate.test(item.owner, project),
  );
}
