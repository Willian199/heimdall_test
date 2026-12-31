import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/mapper/export.dart';
import 'package:heimdall_test/src/util/extension/calls/heimdall_member_extension.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for member pattern rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberCallConstructorTypeNameStartingWithPredicateRules on MemberPredicateBuilder {
  /// Selects members that call constructor type name starting with [prefix].
  MemberPredicateBuilder callConstructorTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_callConstructorTypeNameStartingWithPredicate(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `callConstructorTypeNameStartingWith`.
  MemberPredicateBuilder notCallConstructorTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_memberDoesNotCallConstructorTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that call constructor type name starting with every value in [prefixes].
  MemberPredicateBuilder callConstructorTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map((value) => _callConstructorTypeNameStartingWithPredicate(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'call constructor type name starting with all of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members that call constructor type name starting with at least one value in [prefixes].
  MemberPredicateBuilder callConstructorTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map((value) => _callConstructorTypeNameStartingWithPredicate(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'call constructor type name starting with any of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members that call constructor type name starting with none of [prefixes].
  MemberPredicateBuilder callConstructorTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map((value) => _callConstructorTypeNameStartingWithPredicate(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'call constructor type name starting with none of ${valueList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

/// Condition-side DSL for member pattern rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberCallConstructorTypeNameStartingWithShouldRules on MemberShouldBuilder {
  /// Requires members to call constructor type name starting with [prefix].
  HeimdallRule<HeimdallMember> callConstructorTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_callConstructorTypeNameStartingWithCondition(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `callConstructorTypeNameStartingWith`.
  HeimdallRule<HeimdallMember> notCallConstructorTypeNameStartingWith(
    String prefix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_memberShouldNotCallConstructorTypeNameStartingWith(prefix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members to call constructor type name starting with every value in [prefixes].
  HeimdallRule<HeimdallMember> callConstructorTypeNameStartingWithAllOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map((value) => _callConstructorTypeNameStartingWithCondition(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'call constructor type name starting with all of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires members to call constructor type name starting with at least one value in [prefixes].
  HeimdallRule<HeimdallMember> callConstructorTypeNameStartingWithAnyOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map((value) => _callConstructorTypeNameStartingWithCondition(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'call constructor type name starting with any of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires members to call constructor type name starting with none of [prefixes].
  HeimdallRule<HeimdallMember> callConstructorTypeNameStartingWithNoneOf(
    Iterable<String> prefixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = prefixes.toNonEmptyList('prefixes');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map((value) => _callConstructorTypeNameStartingWithCondition(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'call constructor type name starting with none of ${valueList.join(', ')}'.withPackageOrigin(
          fromPackage,
          resolution: resolution,
        ),
      ),
    );
  }
}

HeimdallCondition<HeimdallMember> _callConstructorTypeNameStartingWithCondition(
  String prefix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return memberCondition(
    'call constructor type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => _memberCallsConstructorTypeName(item, prefix, project, resolution: resolution, fromPackage: fromPackage),
  );
}

bool _memberCallsConstructorTypeName(
  HeimdallMember item,
  String prefix,
  HeimdallProject project, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return item.constructorCallWhere(project, (typeName) => typeName.startsWith(prefix), resolution: resolution, fromPackage: fromPackage) != null;
}

HeimdallCondition<HeimdallMember> _memberShouldNotCallConstructorTypeNameStartingWith(
  String prefix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return prohibitedMemberCondition(
    'call constructor type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => _memberCallsConstructorTypeName(item, prefix, project, resolution: resolution, fromPackage: fromPackage),
  );
}

HeimdallPredicate<HeimdallMember> _callConstructorTypeNameStartingWithPredicate(
  String prefix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'call constructor type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => _memberCallsConstructorTypeName(item, prefix, project, resolution: resolution, fromPackage: fromPackage),
  );
}

HeimdallPredicate<HeimdallMember> _memberDoesNotCallConstructorTypeNameStartingWith(
  String prefix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'not call constructor type name starting with $prefix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => !_memberCallsConstructorTypeName(item, prefix, project, resolution: resolution, fromPackage: fromPackage),
  );
}
