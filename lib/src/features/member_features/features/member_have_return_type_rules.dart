import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for textual method return type rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberHaveReturnTypePredicateRules on MemberPredicateBuilder {
  /// Selects members with textual method return type [type].
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder haveReturnType(String type, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(_memberHasReturnType(type, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `haveReturnType`.
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder notHaveReturnType(String type, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(
      HeimdallPredicate(
        'not have return type $type'.withPackageOrigin(fromPackage, resolution: resolution),
        (item, project) => !item.signatureTypeMatches(
          project,
          (actual) => actual.matchesTypeName(type),
          field: false,
          resolution: resolution,
          fromPackage: fromPackage,
        ),
      ),
    );
  }

  /// Selects members with any textual method return type in [types].
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder haveReturnTypeEqualToAnyOf(
    Iterable<String> types, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = types.toNonEmptyList('types');
    return satisfy(
      HeimdallPredicate.anyOf(
        typeList.map((value) => _memberHasReturnType(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'have any raw return type ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members with every textual method return type in [types].
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder haveReturnTypeEqualToAllOf(
    Iterable<String> types, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = types.toNonEmptyList('types');
    return satisfy(
      HeimdallPredicate.allOf(
        typeList.map((value) => _memberHasReturnType(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'have all raw return types ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members with none of the textual method return types in [types].
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder haveReturnTypeEqualToNoneOf(
    Iterable<String> types, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = types.toNonEmptyList('types');
    return satisfy(
      HeimdallPredicate.noneOf(
        typeList.map((value) => _memberHasReturnType(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'have no raw return type ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for textual method return type rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberHaveReturnTypeShouldRules on MemberShouldBuilder {
  /// Requires members to have textual method return type [type].
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> haveReturnType(String type, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(_memberShouldHaveReturnType(type, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `haveReturnType`.
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> notHaveReturnType(String type, {TypeResolution resolution = TypeResolution.direct, String? fromPackage}) {
    return satisfy(
      prohibitedMemberCondition(
        'have raw return type $type'.withPackageOrigin(fromPackage, resolution: resolution),
        (item, project) => item.signatureTypeMatches(
          project,
          (actual) => actual.matchesTypeName(type),
          field: false,
          resolution: resolution,
          fromPackage: fromPackage,
        ),
      ),
    );
  }

  /// Requires members to have any textual method return type in [types].
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> haveReturnTypeEqualToAnyOf(
    Iterable<String> types, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = types.toNonEmptyList('types');
    return satisfy(
      HeimdallCondition.anyOf(
        typeList.map(
          (value) => _memberShouldHaveReturnType(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have any raw return type ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires members to have every textual method return type in [types].
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> haveReturnTypeEqualToAllOf(
    Iterable<String> types, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = types.toNonEmptyList('types');
    return satisfy(
      HeimdallCondition.allOf(
        typeList.map(
          (value) => _memberShouldHaveReturnType(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have all raw return types ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires members to have none of the textual method return types in [types].
  ///
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> haveReturnTypeEqualToNoneOf(
    Iterable<String> types, {
    TypeResolution resolution = TypeResolution.direct,
    String? fromPackage,
  }) {
    final typeList = types.toNonEmptyList('types');
    return satisfy(
      HeimdallCondition.noneOf(
        typeList.map(
          (value) => _memberShouldHaveReturnType(value, resolution: resolution, fromPackage: fromPackage),
        ),
        description: 'have no raw return type ${typeList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberHasReturnType(
  String type, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'have raw return type $type'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.signatureTypeMatches(
      project,
      (actual) => actual.matchesTypeName(type),
      field: false,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );
}

HeimdallCondition<HeimdallMember> _memberShouldHaveReturnType(
  String type, {
  TypeResolution resolution = TypeResolution.direct,
  String? fromPackage,
}) {
  return memberCondition(
    'have raw return type $type'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => item.signatureTypeMatches(
      project,
      (actual) => actual.matchesTypeName(type),
      field: false,
      resolution: resolution,
      fromPackage: fromPackage,
    ),
  );
}
