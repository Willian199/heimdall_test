import 'package:heimdall_test/heimdall_test.dart';
import 'package:heimdall_test/src/features/helpers/declaration_rule_predicates.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_owner_rule_helpers.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for member owner declaration rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberDeclaredInClassesAssignableStartingWithPredicateRules on MemberPredicateBuilder {
  /// Selects members declared in classes that assignable to type name starting with [prefix].
  MemberPredicateBuilder areDeclaredInClassesAssignableToTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return areDeclaredInClassesThat(_classAssignableToTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `areDeclaredInClassesAssignableToTypeNameStartingWith`.
  MemberPredicateBuilder areNotDeclaredInClassesAssignableToTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return satisfy(_memberDoesNotBeDeclaredInClassesAssignableToTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members declared in classes that assignable to type name starting with any value in [prefixes].
  MemberPredicateBuilder areDeclaredInClassesAssignableToTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.anyOf(
        valueList.map((value) => _classAssignableToTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'assignable to type name starting with any of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members declared in classes that assignable to type name starting with every value in [prefixes].
  MemberPredicateBuilder areDeclaredInClassesAssignableToTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.allOf(
        valueList.map((value) => _classAssignableToTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'assignable to type name starting with all of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members declared in classes that assignable to type name starting with none of [prefixes].
  MemberPredicateBuilder areDeclaredInClassesAssignableToTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return areDeclaredInClassesThat(
      HeimdallPredicate.noneOf(
        valueList.map((value) => _classAssignableToTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'assignable to type name starting with none of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for member owner declaration rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberDeclaredInClassesAssignableStartingWithShouldRules on MemberShouldBuilder {
  /// Requires members to be declared in classes that assignable to type name starting with [prefix].
  HeimdallRule<HeimdallMember> beDeclaredInClassesAssignableToTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return beDeclaredInClassesThat(_classAssignableToTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `beDeclaredInClassesAssignableToTypeNameStartingWith`.
  HeimdallRule<HeimdallMember> notBeDeclaredInClassesAssignableToTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    return notBeDeclaredInClassesThat(_classAssignableToTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members to be declared in classes that assignable to type name starting with any value in [prefixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesAssignableToTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList
            .map((value) => _classAssignableToTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: 'be declared in classes that are assignable to type name starting with any of ${valueList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires members to be declared in classes that assignable to type name starting with every value in [prefixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesAssignableToTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.allOf(
        valueList
            .map((value) => _classAssignableToTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: 'be declared in classes that are assignable to type name starting with all of ${valueList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }

  /// Requires members to be declared in classes that assignable to type name starting with none of [prefixes].
  HeimdallRule<HeimdallMember> beDeclaredInClassesAssignableToTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.hierarchy,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList
            .map((value) => _classAssignableToTypeNameStartingWith(value, resolution: resolution, fromPackage: fromPackage))
            .map(memberShouldBeDeclaredInClassesThat),
        description: 'be declared in classes that are assignable to type name starting with none of ${valueList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

HeimdallPredicate<HeimdallDeclaration> _classAssignableToTypeNameStartingWith(
  String prefix, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
}) => classAssignableToTypeNameStartingWith(
  prefix,
  description: 'assignable to type name starting with $prefix',
  resolution: resolution,
  fromPackage: fromPackage,
);

HeimdallPredicate<HeimdallMember> _memberDoesNotBeDeclaredInClassesAssignableToTypeNameStartingWith(
  String prefix, {
  TypeResolution resolution = TypeResolution.hierarchy,
  String? fromPackage,
}) {
  final classPredicate = _classAssignableToTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage);
  return HeimdallPredicate(
    'not be declared in classes assignable to type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => !classPredicate.test(item.owner, project),
  );
}
