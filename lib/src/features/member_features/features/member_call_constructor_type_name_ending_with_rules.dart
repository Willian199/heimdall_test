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
extension MemberCallConstructorTypeNameEndingWithPredicateRules on MemberPredicateBuilder {
  /// Selects members that call constructor type name ending with [suffix].
  MemberPredicateBuilder callConstructorTypeNameEndingWith(String suffix, {TypeResolution resolution = TypeResolution.textual, String? fromPackage}) {
    return satisfy(_callConstructorTypeNameEndingWithPredicate(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Selects members that do not satisfy `callConstructorTypeNameEndingWith`.
  MemberPredicateBuilder notCallConstructorTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      HeimdallPredicate(
        'not call constructor type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
        (item, project) => !_memberCallsConstructorTypeName(item, suffix, project, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Selects members that call constructor type name ending with every value in [suffixes].
  MemberPredicateBuilder callConstructorTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.allOf(
        valueList.map((value) => _callConstructorTypeNameEndingWithPredicate(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'call constructor type name ending with all of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members that call constructor type name ending with at least one value in [suffixes].
  MemberPredicateBuilder callConstructorTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.anyOf(
        valueList.map((value) => _callConstructorTypeNameEndingWithPredicate(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'call constructor type name ending with any of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Selects members that call constructor type name ending with none of [suffixes].
  MemberPredicateBuilder callConstructorTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallPredicate.noneOf(
        valueList.map((value) => _callConstructorTypeNameEndingWithPredicate(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'call constructor type name ending with none of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

/// Condition-side DSL for member pattern rules.
/// `resolution` controls type lookup. `fromPackage` requires a resolved declaration.
extension MemberCallConstructorTypeNameEndingWithShouldRules on MemberShouldBuilder {
  /// Requires members to call constructor type name ending with [suffix].
  HeimdallRule<HeimdallMember> callConstructorTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(_callConstructorTypeNameEndingWithCondition(suffix, resolution: resolution, fromPackage: fromPackage));
  }

  /// Requires members not to satisfy `callConstructorTypeNameEndingWith`.
  HeimdallRule<HeimdallMember> notCallConstructorTypeNameEndingWith(
    String suffix, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    return satisfy(
      prohibitedMemberCondition(
        'call constructor type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
        (item, project) => _memberCallsConstructorTypeName(item, suffix, project, resolution: resolution, fromPackage: fromPackage),
      ),
    );
  }

  /// Requires members to call constructor type name ending with every value in [suffixes].
  HeimdallRule<HeimdallMember> callConstructorTypeNameEndingWithAllOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.allOf(
        valueList.map((value) => _callConstructorTypeNameEndingWithCondition(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'call constructor type name ending with all of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires members to call constructor type name ending with at least one value in [suffixes].
  HeimdallRule<HeimdallMember> callConstructorTypeNameEndingWithAnyOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.anyOf(
        valueList.map((value) => _callConstructorTypeNameEndingWithCondition(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'call constructor type name ending with any of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }

  /// Requires members to call constructor type name ending with none of [suffixes].
  HeimdallRule<HeimdallMember> callConstructorTypeNameEndingWithNoneOf(
    Iterable<String> suffixes, {
    TypeResolution resolution = TypeResolution.textual,
    String? fromPackage,
  }) {
    final valueList = suffixes.toNonEmptyList('suffixes');
    return satisfy(
      HeimdallCondition.noneOf(
        valueList.map((value) => _callConstructorTypeNameEndingWithCondition(value, resolution: resolution, fromPackage: fromPackage)),
        description: 'call constructor type name ending with none of ${valueList.join(', ')}'.withPackageOrigin(fromPackage, resolution: resolution),
      ),
    );
  }
}

HeimdallCondition<HeimdallMember> _callConstructorTypeNameEndingWithCondition(
  String suffix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return memberCondition(
    'call constructor type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => _memberCallsConstructorTypeName(item, suffix, project, resolution: resolution, fromPackage: fromPackage),
  );
}

bool _memberCallsConstructorTypeName(
  HeimdallMember item,
  String suffix,
  HeimdallProject project, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return item.constructorCallWhere(project, (typeName) => typeName.endsWith(suffix), resolution: resolution, fromPackage: fromPackage) != null;
}

HeimdallPredicate<HeimdallMember> _callConstructorTypeNameEndingWithPredicate(
  String suffix, {
  TypeResolution resolution = TypeResolution.textual,
  String? fromPackage,
}) {
  return HeimdallPredicate(
    'call constructor type name ending with $suffix'.withPackageOrigin(fromPackage, resolution: resolution),
    (item, project) => _memberCallsConstructorTypeName(item, suffix, project, resolution: resolution, fromPackage: fromPackage),
  );
}
