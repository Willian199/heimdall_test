import 'package:heimdall_test/src/core/behavior_rule/heimdall_rule.dart';
import 'package:heimdall_test/src/core/heimdall_condition.dart';
import 'package:heimdall_test/src/core/heimdall_predicate.dart';
import 'package:heimdall_test/src/core/member_rules/member_predicate_builder.dart';
import 'package:heimdall_test/src/core/member_rules/member_should_builder.dart';
import 'package:heimdall_test/src/features/member_features/helpers/member_queries.dart';
import 'package:heimdall_test/src/mapper/model/heimdall_member.dart';
import 'package:heimdall_test/src/util/analysis/member_type_queries.dart';
import 'package:heimdall_test/src/util/extension/iterable_extension.dart';
import 'package:heimdall_test/src/util/extension/string_extension.dart';

/// Predicate-side DSL for textual method return type rules.
extension MemberHaveReturnTypePredicateRules on MemberPredicateBuilder {
  /// Selects members with textual method return type [type].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder haveReturnType(String type, {bool strictNullability = false}) {
    return satisfy(_memberHasReturnType(type, strictNullability: strictNullability));
  }

  /// Selects members that do not satisfy `haveReturnType`.
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder notHaveReturnType(String type, {bool strictNullability = false}) {
    return satisfy(
      HeimdallPredicate(
        'not have return type $type',
        (item, project) => !(item.resolvedReturnTypeName(project)?.matchesTypeName(type, strictNullability: strictNullability) ?? false),
      ),
    );
  }

  /// Selects members with any textual method return type in [types].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder haveReturnTypeEqualToAnyOf(Iterable<String> types, {bool strictNullability = false}) {
    final typeList = types.toNonEmptyList('types');
    return satisfy(
      HeimdallPredicate.anyOf(
        typeList.map((value) => _memberHasReturnType(value, strictNullability: strictNullability)),
        description: 'have any raw return type ${typeList.join(', ')}',
      ),
    );
  }

  /// Selects members with every textual method return type in [types].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder haveReturnTypeEqualToAllOf(Iterable<String> types, {bool strictNullability = false}) {
    final typeList = types.toNonEmptyList('types');
    return satisfy(
      HeimdallPredicate.allOf(
        typeList.map((value) => _memberHasReturnType(value, strictNullability: strictNullability)),
        description: 'have all raw return types ${typeList.join(', ')}',
      ),
    );
  }

  /// Selects members with none of the textual method return types in [types].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  MemberPredicateBuilder haveReturnTypeEqualToNoneOf(Iterable<String> types, {bool strictNullability = false}) {
    final typeList = types.toNonEmptyList('types');
    return satisfy(
      HeimdallPredicate.noneOf(
        typeList.map((value) => _memberHasReturnType(value, strictNullability: strictNullability)),
        description: 'have no raw return type ${typeList.join(', ')}',
      ),
    );
  }
}

/// Condition-side DSL for textual method return type rules.
extension MemberHaveReturnTypeShouldRules on MemberShouldBuilder {
  /// Requires members to have textual method return type [type].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> haveReturnType(String type, {bool strictNullability = false}) {
    return satisfy(_memberShouldHaveReturnType(type, strictNullability: strictNullability));
  }

  /// Requires members not to satisfy `haveReturnType`.
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> notHaveReturnType(String type, {bool strictNullability = false}) {
    return satisfy(
      prohibitedMemberCondition(
        'have raw return type $type',
        (item, project) => item.resolvedReturnTypeName(project)?.matchesTypeName(type, strictNullability: strictNullability) ?? false,
      ),
    );
  }

  /// Requires members to have any textual method return type in [types].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> haveReturnTypeEqualToAnyOf(Iterable<String> types, {bool strictNullability = false}) {
    final typeList = types.toNonEmptyList('types');
    return satisfy(
      HeimdallCondition.anyOf(
        typeList.map((value) => _memberShouldHaveReturnType(value, strictNullability: strictNullability)),
        description: 'have any raw return type ${typeList.join(', ')}',
      ),
    );
  }

  /// Requires members to have every textual method return type in [types].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> haveReturnTypeEqualToAllOf(Iterable<String> types, {bool strictNullability = false}) {
    final typeList = types.toNonEmptyList('types');
    return satisfy(
      HeimdallCondition.allOf(
        typeList.map((value) => _memberShouldHaveReturnType(value, strictNullability: strictNullability)),
        description: 'have all raw return types ${typeList.join(', ')}',
      ),
    );
  }

  /// Requires members to have none of the textual method return types in [types].
  ///
  /// Ignores nullable suffixes at every nesting level by default. Set [strictNullability] to
  /// true to include nullability throughout the type in the comparison.
  /// A bare type name matches any generic arguments; include `<...>` to check them.
  HeimdallRule<HeimdallMember> haveReturnTypeEqualToNoneOf(Iterable<String> types, {bool strictNullability = false}) {
    final typeList = types.toNonEmptyList('types');
    return satisfy(
      HeimdallCondition.noneOf(
        typeList.map((value) => _memberShouldHaveReturnType(value, strictNullability: strictNullability)),
        description: 'have no raw return type ${typeList.join(', ')}',
      ),
    );
  }
}

HeimdallPredicate<HeimdallMember> _memberHasReturnType(String type, {bool strictNullability = false}) {
  return HeimdallPredicate(
    'have raw return type $type',
    (item, project) => item.resolvedReturnTypeName(project)?.matchesTypeName(type, strictNullability: strictNullability) ?? false,
  );
}

HeimdallCondition<HeimdallMember> _memberShouldHaveReturnType(String type, {bool strictNullability = false}) {
  return memberCondition(
    'have raw return type $type',
    (item, project) => item.resolvedReturnTypeName(project)?.matchesTypeName(type, strictNullability: strictNullability) ?? false,
  );
}
